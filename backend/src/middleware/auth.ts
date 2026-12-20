import type { FastifyRequest, FastifyReply } from 'fastify';
import { createRemoteJWKSet, jwtVerify, type JWTPayload } from 'jose';
import { env } from '../config/env.js';
import { pool } from '../config/db.js';
import { getSupabaseAdmin, hasJwtSecret } from '../config/supabase.js';
import { UnauthorizedError } from '../utils/errors.js';
import { USER_ROLES, type AuthenticatedUser, type UserRole } from '../types/domain.js';

declare module 'fastify' {
  interface FastifyRequest {
    user?: AuthenticatedUser;
    accessToken?: string;
  }
}

interface SupabaseJwtPayload extends JWTPayload {
  sub?: string;
  email?: string;
  app_metadata?: { role?: string };
  user_metadata?: { role?: string; full_name?: string };
}

interface ProfileRow {
  id: string;
  full_name: string;
  role: UserRole;
  team_id: string | null;
}

let remoteJwks: ReturnType<typeof createRemoteJWKSet> | null = null;

function getJwks(): ReturnType<typeof createRemoteJWKSet> {
  if (!remoteJwks) {
    remoteJwks = createRemoteJWKSet(
      new URL(`${env.SUPABASE_URL}/auth/v1/.well-known/jwks.json`)
    );
  }
  return remoteJwks;
}

function isValidRole(role: unknown): role is UserRole {
  return typeof role === 'string' && (USER_ROLES as readonly string[]).includes(role);
}

async function verifySupabaseToken(token: string): Promise<SupabaseJwtPayload> {
  // 1. If explicit HS256 JWT secret is configured, verify locally first
  if (hasJwtSecret()) {
    try {
      const secret = new TextEncoder().encode(env.SUPABASE_JWT_SECRET!);
      const { payload } = await jwtVerify(token, secret, {
        algorithms: ['HS256'],
      });
      return payload as SupabaseJwtPayload;
    } catch {
      // Fall through to JWKS / Supabase Auth API
    }
  }

  // 2. Try Supabase public JWKS endpoint (zero extra secrets required)
  try {
    const { payload } = await jwtVerify(token, getJwks());
    return payload as SupabaseJwtPayload;
  } catch {
    // 3. Fallback to Supabase Auth getUser API using SUPABASE_ANON_KEY
    const { data, error } = await getSupabaseAdmin().auth.getUser(token);
    if (error || !data.user) {
      throw new UnauthorizedError('Invalid or expired access token');
    }
    return {
      sub: data.user.id,
      email: data.user.email,
      app_metadata: data.user.app_metadata as { role?: string },
      user_metadata: data.user.user_metadata as { role?: string; full_name?: string },
    };
  }
}

/**
 * Fastify preHandler hook that verifies the Supabase Bearer JWT and
 * attaches the hydrated user profile (including authoritative role & team_id) to `request.user`.
 */
export async function authenticate(
  request: FastifyRequest,
  _reply: FastifyReply
): Promise<void> {
  const authHeader = request.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    throw new UnauthorizedError('Missing or malformed Authorization header');
  }

  const token = authHeader.slice('Bearer '.length).trim();
  if (!token) {
    throw new UnauthorizedError('Empty Bearer token');
  }

  const payload = await verifySupabaseToken(token);
  const userId = payload.sub;
  if (!userId) {
    throw new UnauthorizedError('Token missing subject claim');
  }

  request.accessToken = token;

  const { rows } = await pool.query<ProfileRow>(
    'SELECT id, full_name, role, team_id FROM public.profiles WHERE id = $1 LIMIT 1',
    [userId]
  );

  const profile = rows[0];
  if (profile) {
    request.user = {
      id: profile.id,
      email: payload.email,
      fullName: profile.full_name,
      role: profile.role,
      teamId: profile.team_id,
    };
    return;
  }

  // Never trust user-editable user_metadata for role assignment.
  // Only app_metadata (admin-controlled) is accepted as a fallback when no profile row exists.
  const fallbackRole = payload.app_metadata?.role;
  request.user = {
    id: userId,
    email: payload.email,
    fullName: payload.user_metadata?.full_name ?? payload.email ?? 'User',
    role: isValidRole(fallbackRole) ? fallbackRole : 'citizen',
    teamId: null,
  };
}
