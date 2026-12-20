import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { authenticate } from '../../middleware/auth.js';
import { ForbiddenError } from '../../utils/errors.js';
import {
  ALLOWED_MIME_TYPES,
  createSignedUpload,
  MAX_UPLOAD_SIZE_BYTES,
} from './uploads.service.js';

const signUploadSchema = z.object({
  purpose: z.enum(['report', 'repair_proof', 'inspection']).default('report'),
  mimeType: z.enum(ALLOWED_MIME_TYPES),
  sizeBytes: z
    .number()
    .int()
    .positive()
    .max(MAX_UPLOAD_SIZE_BYTES, `File size must not exceed ${MAX_UPLOAD_SIZE_BYTES} bytes (2 MB)`),
  reportId: z.string().uuid().optional(),
  workOrderId: z.string().uuid().optional(),
  roadSegmentId: z.string().uuid().optional(),
});

export async function uploadsRoutes(app: FastifyInstance): Promise<void> {
  app.post(
    '/uploads/sign',
    { preHandler: [authenticate] },
    async (request, reply) => {
      const body = signUploadSchema.parse(request.body);
      const role = request.user!.role;

      if (body.purpose === 'repair_proof' && !['crew', 'supervisor', 'admin'].includes(role)) {
        throw new ForbiddenError('Only repair crews, supervisors, or admins may upload repair proof photos');
      }
      if (body.purpose === 'inspection' && !['admin', 'supervisor', 'planner'].includes(role)) {
        throw new ForbiddenError('Only staff roles may upload inspection photos');
      }

      const signed = await createSignedUpload(body, request.accessToken);
      return reply.status(201).send(signed);
    }
  );
}
