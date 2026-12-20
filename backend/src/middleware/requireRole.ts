import type { FastifyReply, FastifyRequest } from 'fastify';
import type { UserRole } from '../types/domain.js';
import { ForbiddenError, UnauthorizedError } from '../utils/errors.js';

/**
 * Returns a Fastify preHandler hook that enforces RBAC for the specified roles.
 */
export function requireRole(...allowedRoles: UserRole[]) {
  return async function checkRole(
    request: FastifyRequest,
    _reply: FastifyReply
  ): Promise<void> {
    if (!request.user) {
      throw new UnauthorizedError('Authentication required');
    }

    if (!allowedRoles.includes(request.user.role)) {
      throw new ForbiddenError(
        `Role '${request.user.role}' is not permitted. Required: ${allowedRoles.join(', ')}`
      );
    }
  };
}
