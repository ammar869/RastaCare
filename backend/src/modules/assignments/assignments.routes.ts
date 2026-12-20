import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { pool, withTransaction } from '../../config/db.js';
import { authenticate } from '../../middleware/auth.js';
import { requireRole } from '../../middleware/requireRole.js';
import { REPORT_STATUSES, type ReportStatus } from '../../types/domain.js';
import {
  ConflictError,
  ForbiddenError,
  NotFoundError,
  ValidationError,
} from '../../utils/errors.js';
import { assertValidStatusTransition } from '../reports/state-machine.js';

const createAssignmentSchema = z.object({
  report_id: z.string().uuid(),
  team_id: z.string().uuid(),
  target_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'target_date must be YYYY-MM-DD'),
  notes: z.string().trim().max(1000).optional(),
});

const listAssignmentsQuerySchema = z.object({
  team_id: z.string().uuid().optional(),
  status: z.enum(REPORT_STATUSES).optional(),
  delayed_only: z
    .enum(['true', 'false'])
    .transform((v) => v === 'true')
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  offset: z.coerce.number().int().min(0).default(0),
});

const safeProofPhotoPath = z
  .string()
  .min(1)
  .max(500)
  .refine(
    (p) => p.startsWith('work-orders/') && !p.includes('..') && !p.startsWith('/'),
    'Proof photo path must be a valid work-orders/ storage path'
  );

const updateAssignmentStatusSchema = z.object({
  status: z.enum(['in_progress', 'completed']),
  completion_notes: z.string().trim().max(1000).optional(),
  proof_photo_paths: z.array(safeProofPhotoPath).max(5).optional(),
});

export async function assignmentsRoutes(app: FastifyInstance): Promise<void> {
  // List repair teams (for dispatch & workload views)
  app.get(
    '/teams',
    { preHandler: [authenticate, requireRole('admin', 'supervisor', 'planner', 'crew')] },
    async (_request, reply) => {
      const { rows } = await pool.query(
        `SELECT id, team_name, specialization, is_active, created_at
         FROM public.repair_teams
         ORDER BY team_name ASC`
      );
      return reply.status(200).send({ data: rows });
    }
  );

  // Assign a Verified report to a repair team (Admin, Supervisor)
  app.post(
    '/assignments',
    { preHandler: [authenticate, requireRole('admin', 'supervisor')] },
    async (request, reply) => {
      const body = createAssignmentSchema.parse(request.body);
      const assignedBy = request.user!.id;

      const result = await withTransaction(async (client) => {
        // 1. Lock report and verify status
        const reportRes = await client.query<{ id: string; status: ReportStatus }>(
          'SELECT id, status FROM public.road_reports WHERE id = $1 FOR UPDATE',
          [body.report_id]
        );
        const report = reportRes.rows[0];
        if (!report) {
          throw new NotFoundError('Report not found');
        }

        assertValidStatusTransition(report.status, 'assigned');

        // 2. Verify active repair team
        const teamRes = await client.query<{ id: string; team_name: string; is_active: boolean }>(
          'SELECT id, team_name, is_active FROM public.repair_teams WHERE id = $1',
          [body.team_id]
        );
        const team = teamRes.rows[0];
        if (!team) {
          throw new NotFoundError('Repair team not found');
        }
        if (!team.is_active) {
          throw new ValidationError(`Repair team '${team.team_name}' is currently inactive`);
        }

        // 3. Create assignment
        let assignmentRow;
        try {
          const insertRes = await client.query(
            `INSERT INTO public.repair_assignments (report_id, team_id, assigned_by, target_date, notes)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING
               id,
               report_id,
               team_id,
               assigned_by,
               target_date,
               notes,
               completion_notes,
               assigned_at,
               completed_at,
               (target_date < CURRENT_DATE) AS is_delayed`,
            [body.report_id, body.team_id, assignedBy, body.target_date, body.notes ?? null]
          );
          assignmentRow = insertRes.rows[0];
        } catch (err: unknown) {
          if ((err as { code?: string }).code === '23505') {
            throw new ConflictError('Report already has an active repair assignment');
          }
          throw err;
        }

        // 4. Transition report status -> assigned
        await client.query(
          `UPDATE public.road_reports
           SET status = 'assigned', updated_at = NOW()
           WHERE id = $1`,
          [body.report_id]
        );

        // 5. Log status_history
        await client.query(
          `INSERT INTO public.status_history (report_id, changed_by, old_status, new_status, remarks)
           VALUES ($1, $2, $3, 'assigned', $4)`,
          [
            body.report_id,
            assignedBy,
            report.status,
            body.notes ?? `Assigned to ${team.team_name} (target: ${body.target_date})`,
          ]
        );

        return {
          ...assignmentRow,
          team_name: team.team_name,
          report_status: 'assigned' as const,
        };
      });

      return reply.status(201).send(result);
    }
  );

  // View assignments with is_delayed flag (Supervisor, Admin, Crew)
  app.get(
    '/assignments',
    { preHandler: [authenticate, requireRole('supervisor', 'admin', 'crew')] },
    async (request, reply) => {
      const query = listAssignmentsQuerySchema.parse(request.query);
      const user = request.user!;

      if (user.role === 'crew' && !user.teamId) {
        throw new ForbiddenError('Crew user is not associated with any repair team');
      }

      const conditions: string[] = [];
      const params: unknown[] = [];
      let idx = 1;

      if (user.role === 'crew') {
        conditions.push(`ra.team_id = $${idx++}`);
        params.push(user.teamId);
      } else if (query.team_id) {
        conditions.push(`ra.team_id = $${idx++}`);
        params.push(query.team_id);
      }

      if (query.status) {
        conditions.push(`r.status = $${idx++}`);
        params.push(query.status);
      }

      if (query.delayed_only) {
        conditions.push(`(ra.target_date < CURRENT_DATE AND r.status <> 'completed')`);
      }

      const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

      const countRes = await pool.query<{ total: number }>(
        `SELECT COUNT(*)::int AS total
         FROM public.repair_assignments ra
         JOIN public.road_reports r ON r.id = ra.report_id
         ${whereClause}`,
        params
      );
      const total = countRes.rows[0]?.total ?? 0;

      const listParams = [...params, query.limit, query.offset];
      const { rows } = await pool.query(
        `SELECT
           ra.id,
           ra.report_id,
           r.report_code,
           r.road_name,
           r.category,
           COALESCE(r.verified_severity, r.reporter_severity) AS severity,
           r.priority_score::float8 AS priority_score,
           r.priority_level,
           r.status AS report_status,
           a.id AS area_id,
           a.name AS area_name,
           ra.team_id,
           t.team_name,
           ra.assigned_by,
           ra.target_date,
           ra.notes,
           ra.completion_notes,
           ra.assigned_at,
           ra.completed_at,
           (ra.target_date < CURRENT_DATE AND r.status <> 'completed') AS is_delayed
         FROM public.repair_assignments ra
         JOIN public.road_reports r ON r.id = ra.report_id
         JOIN public.areas a ON a.id = r.area_id
         JOIN public.repair_teams t ON t.id = ra.team_id
         ${whereClause}
         ORDER BY is_delayed DESC, r.priority_score DESC, ra.target_date ASC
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
    }
  );

  // Update assignment progress (Crew, Supervisor, Admin): assigned -> in_progress -> completed
  app.patch(
    '/assignments/:id/status',
    { preHandler: [authenticate, requireRole('crew', 'supervisor', 'admin')] },
    async (request, reply) => {
      const { id } = z.object({ id: z.string().uuid() }).parse(request.params);
      const body = updateAssignmentStatusSchema.parse(request.body);
      const user = request.user!;

      const result = await withTransaction(async (client) => {
        const existingRes = await client.query<{
          id: string;
          report_id: string;
          team_id: string;
          target_date: string;
          report_status: ReportStatus;
        }>(
          `SELECT
             ra.id,
             ra.report_id,
             ra.team_id,
             ra.target_date,
             r.status AS report_status
           FROM public.repair_assignments ra
           JOIN public.road_reports r ON r.id = ra.report_id
           WHERE ra.id = $1
           FOR UPDATE OF ra, r`,
          [id]
        );

        const existing = existingRes.rows[0];
        if (!existing) {
          throw new NotFoundError('Repair assignment not found');
        }

        if (user.role === 'crew' && existing.team_id !== user.teamId) {
          throw new ForbiddenError('Crews can only update assignments belonging to their own team');
        }

        assertValidStatusTransition(existing.report_status, body.status);

        // Update report status
        await client.query(
          `UPDATE public.road_reports
           SET status = $1, updated_at = NOW()
           WHERE id = $2`,
          [body.status, existing.report_id]
        );

        // Update assignment completion metadata if completed
        const updatedAssignmentRes = await client.query(
          `UPDATE public.repair_assignments
           SET
             completion_notes = COALESCE($1, completion_notes),
             completed_at = CASE WHEN $2 = 'completed' THEN NOW() ELSE completed_at END
           WHERE id = $3
           RETURNING
             id,
             report_id,
             team_id,
             assigned_by,
             target_date,
             notes,
             completion_notes,
             assigned_at,
             completed_at,
             (target_date < CURRENT_DATE AND $2 <> 'completed') AS is_delayed`,
          [body.completion_notes ?? null, body.status, id]
        );

        // Insert optional repair proof photos
        if (body.proof_photo_paths && body.proof_photo_paths.length > 0) {
          for (const storagePath of body.proof_photo_paths) {
            await client.query(
              `INSERT INTO public.report_photos (report_id, storage_path, photo_type, uploaded_by)
               VALUES ($1, $2, 'repair_proof', $3)`,
              [existing.report_id, storagePath, user.id]
            );
          }
        }

        // Log status_history
        await client.query(
          `INSERT INTO public.status_history (report_id, changed_by, old_status, new_status, remarks)
           VALUES ($1, $2, $3, $4, $5)`,
          [
            existing.report_id,
            user.id,
            existing.report_status,
            body.status,
            body.completion_notes ?? `Status updated to '${body.status}'`,
          ]
        );

        return {
          assignment: updatedAssignmentRes.rows[0],
          report_status: body.status,
        };
      });

      return reply.status(200).send(result);
    }
  );
}
