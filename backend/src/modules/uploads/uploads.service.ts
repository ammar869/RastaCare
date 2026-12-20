import { randomUUID } from 'node:crypto';
import { GetObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { env } from '../../config/env.js';
import { getSupabaseForUser } from '../../config/supabase.js';
import { AppError } from '../../utils/errors.js';

let s3Client: S3Client | null = null;
function getS3Client(): S3Client {
  if (!s3Client) {
    s3Client = new S3Client({ region: env.AWS_REGION });
  }
  return s3Client;
}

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
  if (!ALLOWED_MIME_TYPES.includes(input.mimeType)) {
    throw new AppError(400, 'INVALID_MIME_TYPE', 'Unsupported image content type');
  }
  if (input.sizeBytes <= 0 || input.sizeBytes > MAX_UPLOAD_SIZE_BYTES) {
    throw new AppError(400, 'FILE_TOO_LARGE', `File size must be between 1 and ${MAX_UPLOAD_SIZE_BYTES} bytes`);
  }

  const path = buildStorageObjectPath(input);

  if (env.S3_BUCKET_NAME) {
    const command = new PutObjectCommand({
      Bucket: env.S3_BUCKET_NAME,
      Key: path,
      ContentType: input.mimeType,
      ContentLength: input.sizeBytes,
    });
    const signedUrl = await getSignedUrl(getS3Client(), command, {
      expiresIn: env.SIGNED_URL_EXPIRES_IN,
    });
    return {
      signedUrl,
      token: '',
      path,
      bucket: env.S3_BUCKET_NAME,
      expiresIn: env.SIGNED_URL_EXPIRES_IN,
    };
  }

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

  if (env.S3_BUCKET_NAME) {
    const client = getS3Client();
    await Promise.all(
      paths.map(async (p) => {
        try {
          const command = new GetObjectCommand({
            Bucket: env.S3_BUCKET_NAME,
            Key: p,
          });
          const url = await getSignedUrl(client, command, {
            expiresIn: env.SIGNED_URL_EXPIRES_IN,
          });
          result.set(p, url);
        } catch {
          result.set(p, null);
        }
      })
    );
    return result;
  }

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
