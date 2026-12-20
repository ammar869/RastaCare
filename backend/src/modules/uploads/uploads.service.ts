import { randomUUID } from 'node:crypto';
import { env } from '../../config/env.js';
import { getSupabaseForUser } from '../../config/supabase.js';
import { AppError } from '../../utils/errors.js';

export const ALLOWED_MIME_TYPES = ['image/jpeg', 'image/webp', 'image/png'] as const;
export type AllowedMimeType = (typeof ALLOWED_MIME_TYPES)[number];

export const MAX_UPLOAD_SIZE_BYTES = 2 * 1024 * 1024; // 2 MB per storage-supabase.md

const MIME_TO_EXT: Record<AllowedMimeType, string> = {
  'image/jpeg': 'jpg',
  'image/webp': 'webp',
  'image/png': 'png',
};

export interface SignUploadInput {
  purpose: 'report' | 'repair_proof' | 'inspection';
  mimeType: AllowedMimeType;
  sizeBytes: number;
  reportId?: string;
  workOrderId?: string;
  roadSegmentId?: string;
}

export interface SignedUploadResult {
  signedUrl: string;
  token: string;
  path: string;
  bucket: string;
  expiresIn: number;
}

/**
 * Builds deterministic object paths matching docs/parts/storage-supabase.md:
 * - reports/{year}/{month}/{report_id}/{uuid}.{ext}
 * - work-orders/{work_order_id}/after/{uuid}.{ext}
 * - inspections/{road_segment_id}/{uuid}.{ext}
 */
export function buildStorageObjectPath(input: SignUploadInput): string {
  const ext = MIME_TO_EXT[input.mimeType];
  const fileId = randomUUID();
  const now = new Date();
  const year = now.getUTCFullYear();
  const month = String(now.getUTCMonth() + 1).padStart(2, '0');

  switch (input.purpose) {
    case 'report':
      return `reports/${year}/${month}/${input.reportId ?? 'unassigned'}/${fileId}.${ext}`;
    case 'repair_proof':
      return `work-orders/${input.workOrderId ?? 'unassigned'}/after/${fileId}.${ext}`;
    case 'inspection':
      return `inspections/${input.roadSegmentId ?? 'unassigned'}/${fileId}.${ext}`;
  }
}

export async function createSignedUpload(
  input: SignUploadInput,
  accessToken?: string
): Promise<SignedUploadResult> {
  const path = buildStorageObjectPath(input);
  const bucket = env.SUPABASE_STORAGE_BUCKET;

  const { data, error } = await getSupabaseForUser(accessToken)
    .storage.from(bucket)
    .createSignedUploadUrl(path);

  if (error || !data) {
    throw new AppError(
      502,
      'STORAGE_ERROR',
      error?.message ?? 'Failed to generate signed upload URL'
    );
  }

  return {
    signedUrl: data.signedUrl,
    token: data.token,
    path: data.path,
    bucket,
    expiresIn: env.SIGNED_URL_EXPIRES_IN,
  };
}

/**
 * Batch-signs storage paths for short-lived private read access (default 3600s).
 * Returns a map of storage_path -> signedUrl (or null if signing failed/skipped).
 */
export async function createSignedReadUrls(
  paths: string[],
  accessToken?: string
): Promise<Map<string, string | null>> {
  const result = new Map<string, string | null>();
  if (paths.length === 0) return result;

  try {
    const { data, error } = await getSupabaseForUser(accessToken)
      .storage.from(env.SUPABASE_STORAGE_BUCKET)
      .createSignedUrls(paths, env.SIGNED_URL_EXPIRES_IN);

    if (error || !data) {
      for (const p of paths) result.set(p, null);
      return result;
    }

    for (const item of data) {
      if (item.path) {
        result.set(item.path, item.signedUrl ?? null);
      }
    }
  } catch {
    for (const p of paths) result.set(p, null);
  }

  return result;
}
