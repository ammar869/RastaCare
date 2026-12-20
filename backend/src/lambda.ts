import awsLambdaFastify from '@fastify/aws-lambda';
import { buildApp } from './app.js';

let cachedHandler: ReturnType<typeof awsLambdaFastify> | null = null;

async function getHandler() {
  if (!cachedHandler) {
    const app = await buildApp();
    cachedHandler = awsLambdaFastify(app);
  }
  return cachedHandler;
}

export const handler = async (...args: Parameters<ReturnType<typeof awsLambdaFastify>>) => {
  const proxy = await getHandler();
  return proxy(...args);
};
