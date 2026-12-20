import awsLambdaFastify from '@fastify/aws-lambda';
import type { APIGatewayProxyEventV2, Context } from 'aws-lambda';
import { buildApp } from './app.js';

let cachedHandler: ReturnType<typeof awsLambdaFastify> | null = null;

async function getHandler() {
  if (!cachedHandler) {
    const app = await buildApp();
    cachedHandler = awsLambdaFastify(app);
  }
  return cachedHandler;
}

export const handler = async (event: APIGatewayProxyEventV2, context: Context) => {
  const proxy = await getHandler();
  return proxy(event, context);
};
