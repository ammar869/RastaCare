import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { env } from './env.js';

let adminClient: SupabaseClient | null = null;

export function hasServiceRoleKey(): boolean {
  const key = env.SUPABASE_SERVICE_ROLE_KEY?.trim();
  return Boolean(key && !key.startsWith('your-'));
}

export function hasJwtSecret(): boolean {
  const secret = env.SUPABASE_JWT_SECRET?.trim();
  return Boolean(secret && !secret.startsWith('your-'));
}

/**
 * Returns the server-side Supabase client (using service role key if configured,
 * otherwise falling back to the anon/publishable key for Auth verification).
 */
export function getSupabaseAdmin(): SupabaseClient {
  if (!adminClient) {
    const key = hasServiceRoleKey()
      ? env.SUPABASE_SERVICE_ROLE_KEY!
      : env.SUPABASE_ANON_KEY;
    adminClient = createClient(env.SUPABASE_URL, key, {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });
  }
  return adminClient;
}

/**
 * Returns a Supabase client scoped to the authenticated user's Bearer JWT,
 * allowing RLS-protected Storage operations without requiring a service role key.
 */
export function getSupabaseForUser(accessToken?: string): SupabaseClient {
  if (hasServiceRoleKey() || !accessToken) {
    return getSupabaseAdmin();
  }
  return createClient(env.SUPABASE_URL, env.SUPABASE_ANON_KEY, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
    global: {
      headers: {
        Authorization: `Bearer ${accessToken}`,
      },
    },
  });
}
