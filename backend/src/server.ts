import { buildApp } from './app.js';
import { pool } from './config/db.js';
import { env } from './config/env.js';

async function start(): Promise<void> {
  const app = await buildApp();

  const shutdown = async (signal: string): Promise<void> => {
    app.log.info({ signal }, 'Shutting down RDRPS backend...');
    await app.close();
    await pool.end();
    process.exit(0);
  };

  process.on('SIGINT', () => void shutdown('SIGINT'));
  process.on('SIGTERM', () => void shutdown('SIGTERM'));

  try {
    await app.listen({ port: env.PORT, host: env.HOST });
    app.log.info(`RDRPS API listening on http://${env.HOST}:${env.PORT}/api/v1`);
  } catch (error) {
    app.log.error(error, 'Failed to start server');
    await pool.end();
    process.exit(1);
  }
}

void start();
