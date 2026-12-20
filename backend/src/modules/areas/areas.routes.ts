import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { pool, withTransaction } from '../../config/db.js';
import { authenticate } from '../../middleware/auth.js';
import { requireRole } from '../../middleware/requireRole.js';
import type { Severity } from '../../types/domain.js';
import { ConflictError, NotFoundError } from '../../utils/errors.js';
import { calculatePriority } from '../prioritization/priority.service.js';

const createAreaSchema = z.object({
  name: z.string().trim().min(2).max(120),
  zone_code: z.string().trim().min(1).max(30),
  traffic_importance: z.number().int().min(1).max(5).default(2),
});

const updateAreaSchema = z
  .object({
    name: z.string().trim().min(2).max(120).optional(),
    zone_code: z.string().trim().min(1).max(30).optional(),
    traffic_importance: z.number().int().min(1).max(5).optional(),
  })
  .refine((data) => Object.keys(data).length > 0, {
    message: 'At least one field must be provided for update',
  });

const idParamSchema = z.object({
  id: z.string().uuid(),
});

export async function areasRoutes(app: FastifyInstance): Promise<void> {
  // List all areas with traffic importance metadata
  app.get('/areas', { preHandler: [authenticate] }, async (_request, reply) => {
    const { rows } = await pool.query(
      `SELECT id, name, zone_code, traffic_importance, created_at
       FROM public.areas
       ORDER BY name ASC`
    );
    return reply.status(200).send({ data: rows });
  });

  // Admin: create area
  app.post(
    '/areas',
    { preHandler: [authenticate, requireRole('admin')] },
    async (request, reply) => {
      const body = createAreaSchema.parse(request.body);
      try {
        const { rows } = await pool.query(
          `INSERT INTO public.areas (name, zone_code, traffic_importance)
           VALUES ($1, $2, $3)
           RETURNING id, name, zone_code, traffic_importance, created_at`,
          [body.name, body.zone_code, body.traffic_importance]
        );
        return reply.status(201).send(rows[0]);
      } catch (err: unknown) {
        if ((err as { code?: string }).code === '23505') {
          throw new ConflictError(`Area '${body.name}' already exists`);
        }
        throw err;
      }
    }
  );

  // Admin: update area traffic weight or metadata
  app.patch(
    '/areas/:id',
    { preHandler: [authenticate, requireRole('admin')] },
    async (request, reply) => {
      const { id } = idParamSchema.parse(request.params);
      const body = updateAreaSchema.parse(request.body);

      const fields: string[] = [];
      const values: unknown[] = [];
      let idx = 1;

      if (body.name !== undefined) {
        fields.push(`name = $${idx++}`);
        values.push(body.name);
      }
      if (body.zone_code !== undefined) {
        fields.push(`zone_code = $${idx++}`);
        values.push(body.zone_code);
      }
      if (body.traffic_importance !== undefined) {
        fields.push(`traffic_importance = $${idx++}`);
        values.push(body.traffic_importance);
      }

      values.push(id);
      const updatedArea = await withTransaction(async (client) => {
        const { rows } = await client.query<{
          id: string;
          name: string;
          zone_code: string;
          traffic_importance: number;
          created_at: string;
        }>(
          `UPDATE public.areas
           SET ${fields.join(', ')}
           WHERE id = $${idx}
           RETURNING id, name, zone_code, traffic_importance, created_at`,
          values
        );

        const area = rows[0];
        if (!area) {
          throw new NotFoundError('Area not found');
        }

        // Recalculate stored priority scores on open reports when traffic_importance changes
        if (body.traffic_importance !== undefined) {
          const openReports = await client.query<{
            id: string;
            effective_severity: Severity;
            safety_risk_level: number;
          }>(
            `SELECT id, COALESCE(verified_severity, reporter_severity) AS effective_severity, safety_risk_level
             FROM public.road_reports
             WHERE area_id = $1
               AND status NOT IN ('completed', 'rejected_duplicate')
             FOR UPDATE`,
            [id]
          );

          for (const rep of openReports.rows) {
            const p = calculatePriority({
              severity: rep.effective_severity,
              trafficImportance: area.traffic_importance,
              safetyRiskLevel: rep.safety_risk_level,
            });
            await client.query(
              `UPDATE public.road_reports
               SET priority_score = $1, priority_level = $2, updated_at = NOW()
               WHERE id = $3`,
              [p.total_score, p.priority_level, rep.id]
            );
          }
        }

        return area;
      });

      return reply.status(200).send(updatedArea);
    }
  );

  // Area-wise maintenance analytics report (Admin, Supervisor, Planner)
  app.get(
    '/analytics/areas',
    { preHandler: [authenticate, requireRole('admin', 'supervisor', 'planner')] },
    async (_request, reply) => {
      const { rows: areaSummaries } = await pool.query(
        `SELECT
           a.id AS area_id,
           a.name AS area_name,
           a.zone_code,
           a.traffic_importance,
           COUNT(r.id)::int AS total_reports,
           COUNT(r.id) FILTER (WHERE r.status = 'pending_review')::int AS pending_review_count,
           COUNT(r.id) FILTER (WHERE r.status = 'verified')::int AS verified_count,
           COUNT(r.id) FILTER (WHERE r.status = 'assigned')::int AS assigned_count,
           COUNT(r.id) FILTER (WHERE r.status = 'in_progress')::int AS in_progress_count,
           COUNT(r.id) FILTER (WHERE r.status = 'completed')::int AS completed_count,
           COUNT(r.id) FILTER (WHERE r.status = 'rejected_duplicate')::int AS rejected_duplicate_count,
           COUNT(r.id) FILTER (WHERE r.status IN ('pending_review', 'verified', 'assigned', 'in_progress'))::int AS open_reports,
           COUNT(r.id) FILTER (
             WHERE r.priority_level IN ('high', 'critical')
               AND r.status IN ('pending_review', 'verified', 'assigned', 'in_progress')
           )::int AS high_priority_hotspots,
           COUNT(ra.id) FILTER (
             WHERE ra.target_date < CURRENT_DATE AND r.status <> 'completed'
           )::int AS delayed_count,
           ROUND(COALESCE(AVG(r.priority_score) FILTER (WHERE r.status <> 'rejected_duplicate'), 0), 2)::float8 AS avg_priority_score,
           COUNT(r.id) FILTER (WHERE COALESCE(r.verified_severity, r.reporter_severity) = 'low')::int AS severity_low,
           COUNT(r.id) FILTER (WHERE COALESCE(r.verified_severity, r.reporter_severity) = 'medium')::int AS severity_medium,
           COUNT(r.id) FILTER (WHERE COALESCE(r.verified_severity, r.reporter_severity) = 'high')::int AS severity_high,
           COUNT(r.id) FILTER (WHERE COALESCE(r.verified_severity, r.reporter_severity) = 'critical')::int AS severity_critical
         FROM public.areas a
         LEFT JOIN public.road_reports r ON r.area_id = a.id
         LEFT JOIN public.repair_assignments ra ON ra.report_id = r.id
         GROUP BY a.id, a.name, a.zone_code, a.traffic_importance
         ORDER BY high_priority_hotspots DESC, open_reports DESC, a.name ASC`
      );

      const { rows: teamWorkload } = await pool.query(
        `SELECT
           t.id AS team_id,
           t.team_name,
           t.specialization,
           t.is_active,
           COUNT(ra.id) FILTER (WHERE r.status = 'assigned')::int AS assigned_count,
           COUNT(ra.id) FILTER (WHERE r.status = 'in_progress')::int AS in_progress_count,
           COUNT(ra.id) FILTER (WHERE r.status = 'completed')::int AS completed_count,
           COUNT(ra.id) FILTER (
             WHERE ra.target_date < CURRENT_DATE AND r.status <> 'completed'
           )::int AS delayed_count
         FROM public.repair_teams t
         LEFT JOIN public.repair_assignments ra ON ra.team_id = t.id
         LEFT JOIN public.road_reports r ON r.id = ra.report_id
         GROUP BY t.id, t.team_name, t.specialization, t.is_active
         ORDER BY t.team_name ASC`
      );

      const totals = areaSummaries.reduce(
        (acc, row) => ({
          total_reports: acc.total_reports + (row.total_reports as number),
          open_reports: acc.open_reports + (row.open_reports as number),
          completed_count: acc.completed_count + (row.completed_count as number),
          high_priority_hotspots: acc.high_priority_hotspots + (row.high_priority_hotspots as number),
          delayed_count: acc.delayed_count + (row.delayed_count as number),
        }),
        {
          total_reports: 0,
          open_reports: 0,
          completed_count: 0,
          high_priority_hotspots: 0,
          delayed_count: 0,
        }
      );

      return reply.status(200).send({
        totals,
        areas: areaSummaries,
        team_workload: teamWorkload,
      });
    }
  );
}
