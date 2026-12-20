import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { pool, withTransaction } from '../../config/db.js';
import { env } from '../../config/env.js';
import { authenticate } from '../../middleware/auth.js';
import { requireRole } from '../../middleware/requireRole.js';
import {
  PRIORITY_LEVELS,
  REPORT_CATEGORIES,
  REPORT_STATUSES,
  SEVERITIES,
  type ReportStatus,
  type Severity,
} from '../../types/domain.js';
import { NotFoundError, ValidationError } from '../../utils/errors.js';
import { buildFeatureCollection, buildPointFeature } from '../../utils/geojson.js';
import { calculatePriority } from '../prioritization/priority.service.js';
import { createSignedReadUrls } from '../uploads/uploads.service.js';
import { assertValidStatusTransition } from './state-machine.js';

const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const safeReportPhotoPath = z
  .string()
  .min(1)
  .max(500)
  .refine(
    (p) => p.startsWith('reports/') && !p.includes('..') && !p.startsWith('/'),
    'Photo path must be a valid reports/ storage path'
  );

const createReportSchema = z
  .object({
    area_id: z.string().uuid(),
    road_name: z.string().trim().min(2).max(200),
    category: z.enum(REPORT_CATEGORIES),
    reporter_severity: z.enum(SEVERITIES),
    description: z.string().trim().min(5).max(2000),
    latitude: z.number().min(-90).max(90).optional(),
    longitude: z.number().min(-180).max(180).optional(),
    safety_risk_level: z.number().int().min(1).max(5).default(2),
    photo_paths: z.array(safeReportPhotoPath).max(5).optional(),
  })
  .refine(
    (data) =>
      (data.latitude === undefined && data.longitude === undefined) ||
      (data.latitude !== undefined && data.longitude !== undefined),
    {
      message: 'Both latitude and longitude must be provided together',
      path: ['latitude'],
    }
  );

const listReportsQuerySchema = z.object({
  area_id: z.string().uuid().optional(),
  status: z.enum(REPORT_STATUSES).optional(),
  priority: z.enum(PRIORITY_LEVELS).optional(),
  severity: z.enum(SEVERITIES).optional(),
  category: z.enum(REPORT_CATEGORIES).optional(),
  mine: z
    .enum(['true', 'false'])
    .transform((v) => v === 'true')
    .optional(),
  search: z.string().trim().max(100).optional(),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  offset: z.coerce.number().int().min(0).default(0),
});

const mapReportsQuerySchema = z.object({
  bbox: z.string().optional(),
  zoom: z.coerce.number().min(0).max(22).optional(),
  area_id: z.string().uuid().optional(),
  status: z.enum(REPORT_STATUSES).optional(),
  priority: z.enum(PRIORITY_LEVELS).optional(),
  severity: z.enum(SEVERITIES).optional(),
});

const verifyReportSchema = z
  .object({
    action: z.enum(['verify', 'reject_duplicate']),
    verified_severity: z.enum(SEVERITIES).optional(),
    safety_risk_level: z.number().int().min(1).max(5).optional(),
    duplicate_of_id: z.string().uuid().optional(),
    remarks: z.string().trim().max(1000).optional(),
  })
  .refine(
    (data) => data.action !== 'verify' || data.verified_severity !== undefined,
    {
      message: 'verified_severity is required when action is verify',
      path: ['verified_severity'],
    }
  );

function parseBbox(rawBbox: string): [number, number, number, number] {
  const parts = rawBbox.split(',').map((p) => Number(p.trim()));
  if (parts.length !== 4 || parts.some((n) => !Number.isFinite(n))) {
    throw new ValidationError('bbox must be 4 comma-separated numbers: minLng,minLat,maxLng,maxLat');
  }
  const [minLng, minLat, maxLng, maxLat] = parts as [number, number, number, number];
  if (minLng >= maxLng || minLat >= maxLat) {
    throw new ValidationError('bbox coordinates must satisfy minLng < maxLng and minLat < maxLat');
  }
  if (minLng < -180 || maxLng > 180 || minLat < -90 || maxLat > 90) {
    throw new ValidationError('bbox coordinates out of WGS84 bounds');
  }
  return [minLng, minLat, maxLng, maxLat];
}

export async function reportsRoutes(app: FastifyInstance): Promise<void> {
  // GeoJSON FeatureCollection for MapLibre OSM view
  app.get(
    '/map/reports',
    { preHandler: [authenticate] },
    async (request, reply) => {
      const query = mapReportsQuerySchema.parse(request.query);
      const conditions: string[] = ['r.location IS NOT NULL'];
      const params: unknown[] = [];
      let idx = 1;

      if (query.bbox) {
        const [minLng, minLat, maxLng, maxLat] = parseBbox(query.bbox);
        conditions.push(
          `ST_Intersects(r.location::geometry, ST_MakeEnvelope($${idx++}, $${idx++}, $${idx++}, $${idx++}, 4326))`
        );
        params.push(minLng, minLat, maxLng, maxLat);
      }

      if (query.status) {
        conditions.push(`r.status = $${idx++}`);
        params.push(query.status);
      } else {
        conditions.push(`r.status <> 'rejected_duplicate'`);
      }

      if (query.area_id) {
        conditions.push(`r.area_id = $${idx++}`);
        params.push(query.area_id);
      }

      if (query.priority) {
        conditions.push(`r.priority_level = $${idx++}`);
        params.push(query.priority);
      }

      if (query.severity) {
        conditions.push(`COALESCE(r.verified_severity, r.reporter_severity) = $${idx++}`);
        params.push(query.severity);
      }

      const { rows } = await pool.query<{
        id: string;
        report_code: string;
        area_id: string;
        road_name: string;
        category: string;
        severity: Severity;
        priority_score: string;
        priority_level: string;
        status: ReportStatus;
        confirmation_count: number;
        created_at: string;
        longitude: number;
        latitude: number;
      }>(
        `SELECT
           r.id,
           r.report_code,
           r.area_id,
           r.road_name,
           r.category,
           COALESCE(r.verified_severity, r.reporter_severity) AS severity,
           r.priority_score,
           r.priority_level,
           r.status,
           r.confirmation_count,
           r.created_at,
           ST_X(r.location::geometry)::float8 AS longitude,
           ST_Y(r.location::geometry)::float8 AS latitude
         FROM public.road_reports r
         WHERE ${conditions.join(' AND ')}
         ORDER BY r.priority_score DESC, r.created_at DESC
         LIMIT 1000`,
        params
      );

      const features = rows.map((row) =>
        buildPointFeature(
          row.longitude,
          row.latitude,
          {
            id: row.id,
            report_code: row.report_code,
            area_id: row.area_id,
            road_name: row.road_name,
            category: row.category,
            severity: row.severity,
            priority_score: Number(row.priority_score),
            priority_level: row.priority_level,
            status: row.status,
            confirmation_count: row.confirmation_count,
            created_at: row.created_at,
          },
          row.id
        )
      );

      return reply.status(200).send(buildFeatureCollection(features));
    }
  );

  // Create road damage report (Citizen, Admin, Supervisor)
  app.post(
    '/reports',
    { preHandler: [authenticate, requireRole('citizen', 'admin', 'supervisor')] },
    async (request, reply) => {
      const body = createReportSchema.parse(request.body);
      const userId = request.user!.id;

      const result = await withTransaction(async (client) => {
        // 1. Validate area & fetch traffic_importance
        const areaRes = await client.query<{ id: string; name: string; traffic_importance: number }>(
          'SELECT id, name, traffic_importance FROM public.areas WHERE id = $1',
          [body.area_id]
        );
        const area = areaRes.rows[0];
        if (!area) {
          throw new NotFoundError('Selected area does not exist');
        }

        // 2. Nearby 25m duplicate proximity check & optional road segment snapping
        let nearbyDuplicates: Array<{
          id: string;
          report_code: string;
          road_name: string;
          category: string;
          status: string;
          distance_meters: number;
        }> = [];
        let snappedSegmentId: string | null = null;

        if (body.latitude !== undefined && body.longitude !== undefined) {
          const dupRes = await client.query<{
            id: string;
            report_code: string;
            road_name: string;
            category: string;
            status: string;
            distance_meters: number;
          }>(
            `SELECT
               id,
               report_code,
               road_name,
               category,
               status,
               ROUND(ST_Distance(location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography)::numeric, 2)::float8 AS distance_meters
             FROM public.road_reports
             WHERE location IS NOT NULL
               AND status NOT IN ('rejected_duplicate', 'completed')
               AND ST_DWithin(
                 location,
                 ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography,
                 $3
               )
             ORDER BY distance_meters ASC
             LIMIT 5`,
            [body.longitude, body.latitude, env.DUPLICATE_RADIUS_METERS]
          );
          nearbyDuplicates = dupRes.rows;

          const segRes = await client.query<{ id: string }>(
            `SELECT id
             FROM public.road_segments
             WHERE ST_DWithin(
               geom::geography,
               ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography,
               30
             )
             ORDER BY ST_Distance(geom::geography, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography) ASC
             LIMIT 1`,
            [body.longitude, body.latitude]
          );
          snappedSegmentId = segRes.rows[0]?.id ?? null;
        }

        // 3. Calculate initial transparent priority score
        const priority = calculatePriority({
          severity: body.reporter_severity,
          trafficImportance: area.traffic_importance,
          safetyRiskLevel: body.safety_risk_level,
        });

        // 4. Insert report
        const hasCoords = body.latitude !== undefined && body.longitude !== undefined;
        const insertRes = await client.query(
          `INSERT INTO public.road_reports (
             reporter_id,
             area_id,
             road_segment_id,
             road_name,
             category,
             reporter_severity,
             safety_risk_level,
             priority_score,
             priority_level,
             status,
             location,
             description
           )
           VALUES (
             $1, $2, $3, $4, $5, $6, $7, $8, $9, 'pending_review',
             ${hasCoords ? 'ST_SetSRID(ST_MakePoint($11, $12), 4326)::geography' : 'NULL'},
             $10
           )
           RETURNING
             id,
             report_code,
             reporter_id,
             area_id,
             road_segment_id,
             road_name,
             category,
             reporter_severity,
             verified_severity,
             safety_risk_level,
             priority_score,
             priority_level,
             status,
             description,
             confirmation_count,
             created_at,
             updated_at`,
          hasCoords
            ? [
                userId,
                body.area_id,
                snappedSegmentId,
                body.road_name,
                body.category,
                body.reporter_severity,
                body.safety_risk_level,
                priority.total_score,
                priority.priority_level,
                body.description,
                body.longitude,
                body.latitude,
              ]
            : [
                userId,
                body.area_id,
                snappedSegmentId,
                body.road_name,
                body.category,
                body.reporter_severity,
                body.safety_risk_level,
                priority.total_score,
                priority.priority_level,
                body.description,
              ]
        );

        const report = insertRes.rows[0];

        // 5. Insert optional damage photo metadata
        if (body.photo_paths && body.photo_paths.length > 0) {
          for (const storagePath of body.photo_paths) {
            await client.query(
              `INSERT INTO public.report_photos (report_id, storage_path, photo_type, uploaded_by)
               VALUES ($1, $2, 'damage', $3)`,
              [report.id, storagePath, userId]
            );
          }
        }

        // 6. Log initial status_history
        await client.query(
          `INSERT INTO public.status_history (report_id, changed_by, old_status, new_status, remarks)
           VALUES ($1, $2, NULL, 'pending_review', 'Report submitted')`,
          [report.id, userId]
        );

        return {
          report: {
            ...report,
            priority_score: Number(report.priority_score),
            area_name: area.name,
            latitude: body.latitude ?? null,
            longitude: body.longitude ?? null,
          },
          priority_breakdown: priority,
          duplicate_warning: nearbyDuplicates.length > 0,
          nearby_duplicates: nearbyDuplicates,
        };
      });

      return reply.status(201).send(result);
    }
  );

  // Filterable list of reports
  app.get('/reports', { preHandler: [authenticate] }, async (request, reply) => {
    const query = listReportsQuerySchema.parse(request.query);
    const conditions: string[] = [];
    const params: unknown[] = [];
    let idx = 1;

    if (query.area_id) {
      conditions.push(`r.area_id = $${idx++}`);
      params.push(query.area_id);
    }
    if (query.status) {
      conditions.push(`r.status = $${idx++}`);
      params.push(query.status);
    }
    if (query.priority) {
      conditions.push(`r.priority_level = $${idx++}`);
      params.push(query.priority);
    }
    if (query.severity) {
      conditions.push(`COALESCE(r.verified_severity, r.reporter_severity) = $${idx++}`);
      params.push(query.severity);
    }
    if (query.category) {
      conditions.push(`r.category = $${idx++}`);
      params.push(query.category);
    }
    if (query.mine) {
      conditions.push(`r.reporter_id = $${idx++}`);
      params.push(request.user!.id);
    }
    if (request.user!.role === 'citizen') {
      conditions.push(`(r.status <> 'rejected_duplicate' OR r.reporter_id = $${idx++})`);
      params.push(request.user!.id);
    }
    if (query.search) {
      conditions.push(`(r.report_code ILIKE $${idx} OR r.road_name ILIKE $${idx})`);
      params.push(`%${query.search}%`);
      idx++;
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const countRes = await pool.query<{ total: number }>(
      `SELECT COUNT(*)::int AS total FROM public.road_reports r ${whereClause}`,
      params
    );
    const total = countRes.rows[0]?.total ?? 0;

    const listParams = [...params, query.limit, query.offset];
    const { rows } = await pool.query(
      `SELECT
         r.id,
         r.report_code,
         r.reporter_id,
         p.full_name AS reporter_name,
         r.area_id,
         a.name AS area_name,
         a.traffic_importance,
         r.road_name,
         r.category,
         r.reporter_severity,
         r.verified_severity,
         r.safety_risk_level,
         r.priority_score::float8 AS priority_score,
         r.priority_level,
         r.status,
         r.confirmation_count,
         ST_X(r.location::geometry)::float8 AS longitude,
         ST_Y(r.location::geometry)::float8 AS latitude,
         r.description,
         r.created_at,
         r.updated_at
       FROM public.road_reports r
       JOIN public.areas a ON a.id = r.area_id
       JOIN public.profiles p ON p.id = r.reporter_id
       ${whereClause}
       ORDER BY r.priority_score DESC, r.created_at DESC
       LIMIT $${idx++} OFFSET $${idx}`,
      listParams
    );

    return reply.status(200).send({
      data: rows,
      pagination: {
        total,
        limit: query.limit,
        offset: query.offset,
      },
    });
  });

  // Full report details by UUID or report_code (RDR-2026-XXXX)
  app.get('/reports/:id', { preHandler: [authenticate] }, async (request, reply) => {
    const { id } = z.object({ id: z.string().min(1) }).parse(request.params);
    const isUuid = UUID_REGEX.test(id);

    const { rows } = await pool.query<{
      id: string;
      report_code: string;
      reporter_id: string;
      reporter_name: string;
      area_id: string;
      area_name: string;
      zone_code: string;
      traffic_importance: number;
      road_segment_id: string | null;
      duplicate_of_id: string | null;
      road_name: string;
      category: string;
      reporter_severity: Severity;
      verified_severity: Severity | null;
      safety_risk_level: number;
      priority_score: number;
      priority_level: string;
      status: ReportStatus;
      longitude: number | null;
      latitude: number | null;
      description: string;
      confirmation_count: number;
      created_at: string;
      updated_at: string;
    }>(
      `SELECT
         r.id,
         r.report_code,
         r.reporter_id,
         p.full_name AS reporter_name,
         r.area_id,
         a.name AS area_name,
         a.zone_code,
         a.traffic_importance,
         r.road_segment_id,
         r.duplicate_of_id,
         r.road_name,
         r.category,
         r.reporter_severity,
         r.verified_severity,
         r.safety_risk_level,
         r.priority_score::float8 AS priority_score,
         r.priority_level,
         r.status,
         ST_X(r.location::geometry)::float8 AS longitude,
         ST_Y(r.location::geometry)::float8 AS latitude,
         r.description,
         r.confirmation_count,
         r.created_at,
         r.updated_at
       FROM public.road_reports r
       JOIN public.areas a ON a.id = r.area_id
       JOIN public.profiles p ON p.id = r.reporter_id
       WHERE ${isUuid ? 'r.id = $1' : 'r.report_code = $1'}
       LIMIT 1`,
      [id]
    );

    const report = rows[0];
    if (!report) {
      throw new NotFoundError('Report not found');
    }

    const user = request.user!;
    if (
      user.role === 'citizen' &&
      report.status === 'rejected_duplicate' &&
      report.reporter_id !== user.id
    ) {
      throw new NotFoundError('Report not found');
    }

    const effectiveSeverity = report.verified_severity ?? report.reporter_severity;
    const priorityBreakdown = calculatePriority({
      severity: effectiveSeverity,
      trafficImportance: report.traffic_importance,
      safetyRiskLevel: report.safety_risk_level,
    });

    const [assignmentRes, photosRes, historyRes] = await Promise.all([
      pool.query(
        `SELECT
           ra.id,
           ra.team_id,
           t.team_name,
           t.specialization,
           ra.assigned_by,
           ra.target_date,
           ra.notes,
           ra.completion_notes,
           ra.assigned_at,
           ra.completed_at,
           (ra.target_date < CURRENT_DATE AND $2 <> 'completed') AS is_delayed
         FROM public.repair_assignments ra
         JOIN public.repair_teams t ON t.id = ra.team_id
         WHERE ra.report_id = $1
         LIMIT 1`,
        [report.id, report.status]
      ),
      pool.query<{
        id: string;
        storage_path: string;
        photo_type: string;
        uploaded_by: string;
        created_at: string;
      }>(
        `SELECT id, storage_path, photo_type, uploaded_by, created_at
         FROM public.report_photos
         WHERE report_id = $1
         ORDER BY created_at ASC`,
        [report.id]
      ),
      pool.query(
        `SELECT
           sh.id,
           sh.changed_by,
           pr.full_name AS changed_by_name,
           pr.role AS changed_by_role,
           sh.old_status,
           sh.new_status,
           sh.remarks,
           sh.created_at
         FROM public.status_history sh
         JOIN public.profiles pr ON pr.id = sh.changed_by
         WHERE sh.report_id = $1
         ORDER BY sh.created_at ASC, sh.id ASC`,
        [report.id]
      ),
    ]);

    const photoPaths = photosRes.rows.map((ph) => ph.storage_path);
    const signedUrls = await createSignedReadUrls(photoPaths, request.accessToken);
    const photos = photosRes.rows.map((ph) => ({
      ...ph,
      signed_url: signedUrls.get(ph.storage_path) ?? null,
    }));

    return reply.status(200).send({
      report,
      priority_breakdown: priorityBreakdown,
      assignment: user.role === 'citizen' ? null : (assignmentRes.rows[0] ?? null),
      photos,
      status_history: historyRes.rows,
    });
  });

  // Admin: Verify report or mark as Rejected / Duplicate
  app.patch(
    '/reports/:id/verify',
    { preHandler: [authenticate, requireRole('admin')] },
    async (request, reply) => {
      const { id } = z.object({ id: z.string().uuid() }).parse(request.params);
      const body = verifyReportSchema.parse(request.body);
      const adminId = request.user!.id;

      const result = await withTransaction(async (client) => {
        const existingRes = await client.query<{
          id: string;
          status: ReportStatus;
          area_id: string;
          safety_risk_level: number;
          traffic_importance: number;
        }>(
          `SELECT r.id, r.status, r.area_id, r.safety_risk_level, a.traffic_importance
           FROM public.road_reports r
           JOIN public.areas a ON a.id = r.area_id
           WHERE r.id = $1
           FOR UPDATE OF r`,
          [id]
        );

        const existing = existingRes.rows[0];
        if (!existing) {
          throw new NotFoundError('Report not found');
        }

        const nextStatus: ReportStatus =
          body.action === 'verify' ? 'verified' : 'rejected_duplicate';
        assertValidStatusTransition(existing.status, nextStatus);

        if (body.action === 'verify') {
          const safetyRisk = body.safety_risk_level ?? existing.safety_risk_level;
          const priority = calculatePriority({
            severity: body.verified_severity!,
            trafficImportance: existing.traffic_importance,
            safetyRiskLevel: safetyRisk,
          });

          const updatedRes = await client.query(
            `UPDATE public.road_reports
             SET
               verified_severity = $1,
               safety_risk_level = $2,
               priority_score = $3,
               priority_level = $4,
               status = 'verified',
               updated_at = NOW()
             WHERE id = $5
             RETURNING *`,
            [
              body.verified_severity,
              safetyRisk,
              priority.total_score,
              priority.priority_level,
              id,
            ]
          );

          await client.query(
            `INSERT INTO public.status_history (report_id, changed_by, old_status, new_status, remarks)
             VALUES ($1, $2, $3, 'verified', $4)`,
            [
              id,
              adminId,
              existing.status,
              body.remarks ?? `Verified with severity '${body.verified_severity}'`,
            ]
          );

          return {
            report: {
              ...updatedRes.rows[0],
              priority_score: Number(updatedRes.rows[0].priority_score),
            },
            priority_breakdown: priority,
          };
        } else {
          if (body.duplicate_of_id) {
            if (body.duplicate_of_id === id) {
              throw new ValidationError('A report cannot be a duplicate of itself');
            }
            const dupCheck = await client.query(
              'UPDATE public.road_reports SET confirmation_count = confirmation_count + 1, updated_at = NOW() WHERE id = $1 RETURNING id',
              [body.duplicate_of_id]
            );
            if (dupCheck.rows.length === 0) {
              throw new NotFoundError('Referenced duplicate_of_id report not found');
            }
          }

          const updatedRes = await client.query(
            `UPDATE public.road_reports
             SET
               status = 'rejected_duplicate',
               duplicate_of_id = $1,
               updated_at = NOW()
             WHERE id = $2
             RETURNING *`,
            [body.duplicate_of_id ?? null, id]
          );

          await client.query(
            `INSERT INTO public.status_history (report_id, changed_by, old_status, new_status, remarks)
             VALUES ($1, $2, $3, 'rejected_duplicate', $4)`,
            [
              id,
              adminId,
              existing.status,
              body.remarks ?? 'Marked as rejected / duplicate',
            ]
          );

          return {
            report: {
              ...updatedRes.rows[0],
              priority_score: Number(updatedRes.rows[0].priority_score),
            },
          };
        }
      });

      return reply.status(200).send(result);
    }
  );
}
