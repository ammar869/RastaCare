import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import Fastify, { type FastifyInstance } from 'fastify';
import { env } from './config/env.js';
import { areasRoutes } from './modules/areas/areas.routes.js';
import { assignmentsRoutes } from './modules/assignments/assignments.routes.js';
import { healthRoutes } from './modules/health/health.routes.js';
import { reportsRoutes } from './modules/reports/reports.routes.js';
import { uploadsRoutes } from './modules/uploads/uploads.routes.js';
import { errorHandler } from './utils/errors.js';

export async function buildApp(): Promise<FastifyInstance> {
  const app = Fastify({
    logger:
      env.NODE_ENV === 'test'
        ? false
        : {
            level: env.LOG_LEVEL,
          },
  });

  await app.register(helmet);
  const isWildcardCors = env.CORS_ORIGIN === '*';
  await app.register(cors, {
    origin: isWildcardCors ? '*' : env.CORS_ORIGIN.split(',').map((o) => o.trim()),
    credentials: !isWildcardCors,
  });

  app.setErrorHandler(errorHandler);

  await app.register(
    async (v1) => {
      await v1.register(healthRoutes);
      await v1.register(uploadsRoutes);
      await v1.register(areasRoutes);
      await v1.register(reportsRoutes);
      await v1.register(assignmentsRoutes);
    },
    { prefix: '/api/v1' }
  );

  return app;
}
