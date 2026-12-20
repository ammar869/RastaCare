import { SignJWT } from 'jose';
import { afterAll, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import type { FastifyInstance } from 'fastify';

// Set required env vars before importing app
process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = 'postgresql://postgres:postgres@localhost:54322/postgres';
process.env.SUPABASE_URL = 'https://example.supabase.co';
process.env.SUPABASE_ANON_KEY = 'test-anon-key';
process.env.SUPABASE_SERVICE_ROLE_KEY = 'test-service-role-key';
process.env.SUPABASE_JWT_SECRET = 'super-secret-jwt-token-for-vitest-at-least-32-chars';

const mockQuery = vi.fn();
const mockClientQuery = vi.fn();
const mockRelease = vi.fn();
const mockCreateSignedUploadUrl = vi.fn();
const mockCreateSignedUrls = vi.fn();

vi.mock('../src/config/db.js', () => ({
  pool: {
    query: (...args: unknown[]) => mockQuery(...args),
    connect: async () => ({
      query: (...args: unknown[]) => mockClientQuery(...args),
      release: mockRelease,
    }),
    end: vi.fn(),
  },
  withTransaction: async <T>(fn: (client: { query: typeof mockClientQuery }) => Promise<T>) => {
    return fn({ query: mockClientQuery });
  },
}));

vi.mock('../src/config/supabase.js', () => {
  const client = {
    storage: {
      from: () => ({
        createSignedUploadUrl: (...args: unknown[]) => mockCreateSignedUploadUrl(...args),
        createSignedUrls: (...args: unknown[]) => mockCreateSignedUrls(...args),
      }),
    },
    auth: {
      getUser: vi.fn().mockResolvedValue({ data: { user: null }, error: new Error('Invalid') }),
    },
  };
  return {
    hasServiceRoleKey: () => false,
    hasJwtSecret: () => true,
    getSupabaseAdmin: () => client,
    getSupabaseForUser: () => client,
  };
});

async function makeToken(sub: string, role: string): Promise<string> {
  const secret = new TextEncoder().encode(process.env.SUPABASE_JWT_SECRET!);
  return new SignJWT({ role, app_metadata: { role } })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(sub)
    .setIssuedAt()
    .setExpirationTime('1h')
    .sign(secret);
}

describe('RDRPS REST API Integration Tests', () => {
  let app: FastifyInstance;

  const CITIZEN_ID = '11111111-1111-4111-8111-111111111111';
  const ADMIN_ID = '22222222-2222-4222-8222-222222222222';
  const SUPERVISOR_ID = '33333333-3333-4333-8333-333333333333';
  const CREW_ID = '44444444-4444-4444-8444-444444444444';
  const TEAM_ID = '55555555-5555-4555-8555-555555555555';
  const OTHER_TEAM_ID = '66666666-6666-4666-8666-666666666666';
  const AREA_ID = '77777777-7777-4777-8777-777777777777';
  const REPORT_ID = '88888888-8888-4888-8888-888888888888';
  const ASSIGNMENT_ID = '99999999-9999-4999-8999-999999999999';

  beforeAll(async () => {
    const { buildApp } = await import('../src/app.js');
    app = await buildApp();
  });

  afterAll(async () => {
    await app.close();
  });

  beforeEach(() => {
    vi.clearAllMocks();
  });

  describe('GET /api/v1/health', () => {
    it('returns 200 when database is connected', async () => {
      mockQuery.mockResolvedValueOnce({ rows: [{ '?column?': 1 }] });

      const res = await app.inject({ method: 'GET', url: '/api/v1/health' });
      expect(res.statusCode).toBe(200);
      expect(res.json()).toMatchObject({ status: 'ok', database: 'connected' });
    });

    it('returns 503 when database query fails', async () => {
      mockQuery.mockRejectedValueOnce(new Error('Connection refused'));

      const res = await app.inject({ method: 'GET', url: '/api/v1/health' });
      expect(res.statusCode).toBe(503);
      expect(res.json()).toMatchObject({ status: 'error', database: 'disconnected' });
    });
  });

  describe('Auth & RBAC Enforcement', () => {
    it('returns 401 when Authorization header is missing', async () => {
      const res = await app.inject({ method: 'GET', url: '/api/v1/areas' });
      expect(res.statusCode).toBe(401);
    });

    it('forbids citizen from verifying a report (403)', async () => {
      const token = await makeToken(CITIZEN_ID, 'citizen');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: CITIZEN_ID, full_name: 'Ali', role: 'citizen', team_id: null }],
      });

      const res = await app.inject({
        method: 'PATCH',
        url: `/api/v1/reports/${REPORT_ID}/verify`,
        headers: { authorization: `Bearer ${token}` },
        payload: { action: 'verify', verified_severity: 'high' },
      });

      expect(res.statusCode).toBe(403);
    });

    it('forbids crew from updating another team assignment (403)', async () => {
      const token = await makeToken(CREW_ID, 'crew');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: CREW_ID, full_name: 'Crew 1', role: 'crew', team_id: TEAM_ID }],
      });
      mockClientQuery.mockResolvedValueOnce({
        rows: [
          {
            id: ASSIGNMENT_ID,
            report_id: REPORT_ID,
            team_id: OTHER_TEAM_ID,
            target_date: '2026-12-10',
            report_status: 'assigned',
          },
        ],
      });

      const res = await app.inject({
        method: 'PATCH',
        url: `/api/v1/assignments/${ASSIGNMENT_ID}/status`,
        headers: { authorization: `Bearer ${token}` },
        payload: { status: 'in_progress' },
      });

      expect(res.statusCode).toBe(403);
    });
  });

  describe('POST /api/v1/uploads/sign', () => {
    it('returns signed upload URL for valid image metadata', async () => {
      const token = await makeToken(CITIZEN_ID, 'citizen');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: CITIZEN_ID, full_name: 'Ali', role: 'citizen', team_id: null }],
      });
      mockCreateSignedUploadUrl.mockResolvedValueOnce({
        data: {
          signedUrl: 'https://example.supabase.co/storage/v1/upload/sign/road-media/test.jpg',
          token: 'upload-token',
          path: 'reports/2026/12/unassigned/test.jpg',
        },
        error: null,
      });

      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/uploads/sign',
        headers: { authorization: `Bearer ${token}` },
        payload: {
          purpose: 'report',
          mimeType: 'image/jpeg',
          sizeBytes: 420_000,
        },
      });

      expect(res.statusCode).toBe(201);
      expect(res.json()).toMatchObject({
        bucket: 'road-media',
        token: 'upload-token',
      });
    });

    it('rejects files larger than 2 MB (400)', async () => {
      const token = await makeToken(CITIZEN_ID, 'citizen');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: CITIZEN_ID, full_name: 'Ali', role: 'citizen', team_id: null }],
      });

      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/uploads/sign',
        headers: { authorization: `Bearer ${token}` },
        payload: {
          purpose: 'report',
          mimeType: 'image/jpeg',
          sizeBytes: 5_000_000,
        },
      });

      expect(res.statusCode).toBe(400);
    });
  });

  describe('Reports & Map GeoJSON Feed', () => {
    it('creates a report with initial priority score and duplicate warning', async () => {
      const token = await makeToken(CITIZEN_ID, 'citizen');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: CITIZEN_ID, full_name: 'Ali', role: 'citizen', team_id: null }],
      });

      mockClientQuery
        // 1. Area lookup (traffic_importance = 4 -> 80)
        .mockResolvedValueOnce({
          rows: [{ id: AREA_ID, name: 'Sector F-10', traffic_importance: 4 }],
        })
        // 2. 25m duplicate check
        .mockResolvedValueOnce({
          rows: [
            {
              id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
              report_code: 'RDR-2026-0001',
              road_name: 'Jinnah Ave',
              category: 'pothole',
              status: 'verified',
              distance_meters: 12.4,
            },
          ],
        })
        // 3. Road segment snap
        .mockResolvedValueOnce({ rows: [] })
        // 4. Insert road_reports
        .mockResolvedValueOnce({
          rows: [
            {
              id: REPORT_ID,
              report_code: 'RDR-2026-0002',
              reporter_id: CITIZEN_ID,
              area_id: AREA_ID,
              road_segment_id: null,
              road_name: 'Jinnah Avenue',
              category: 'pothole',
              reporter_severity: 'high',
              verified_severity: null,
              safety_risk_level: 3,
              priority_score: '72.75',
              priority_level: 'high',
              status: 'pending_review',
              description: 'Deep pothole near pedestrian crossing',
              confirmation_count: 1,
              created_at: '2026-12-05T16:00:00.000Z',
              updated_at: '2026-12-05T16:00:00.000Z',
            },
          ],
        })
        // 5. Insert status_history
        .mockResolvedValueOnce({ rows: [] });

      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/reports',
        headers: { authorization: `Bearer ${token}` },
        payload: {
          area_id: AREA_ID,
          road_name: 'Jinnah Avenue',
          category: 'pothole',
          reporter_severity: 'high',
          safety_risk_level: 3,
          description: 'Deep pothole near pedestrian crossing',
          latitude: 33.6844,
          longitude: 73.0479,
        },
      });

      expect(res.statusCode).toBe(201);
      const body = res.json();
      expect(body.report.report_code).toBe('RDR-2026-0002');
      expect(body.priority_breakdown.total_score).toBe(72.75);
      expect(body.priority_breakdown.priority_level).toBe('high');
      expect(body.duplicate_warning).toBe(true);
      expect(body.nearby_duplicates).toHaveLength(1);
    });

    it('returns GeoJSON FeatureCollection for /map/reports with valid bbox', async () => {
      const token = await makeToken(CITIZEN_ID, 'citizen');
      mockQuery
        .mockResolvedValueOnce({
          rows: [{ id: CITIZEN_ID, full_name: 'Ali', role: 'citizen', team_id: null }],
        })
        .mockResolvedValueOnce({
          rows: [
            {
              id: REPORT_ID,
              report_code: 'RDR-2026-0002',
              area_id: AREA_ID,
              road_name: 'Jinnah Avenue',
              category: 'pothole',
              severity: 'high',
              priority_score: '72.75',
              priority_level: 'high',
              status: 'verified',
              confirmation_count: 1,
              created_at: '2026-12-05T16:00:00.000Z',
              longitude: 73.0479,
              latitude: 33.6844,
            },
          ],
        });

      const res = await app.inject({
        method: 'GET',
        url: '/api/v1/map/reports?bbox=72.9,33.6,73.2,33.8&zoom=14',
        headers: { authorization: `Bearer ${token}` },
      });

      expect(res.statusCode).toBe(200);
      const geojson = res.json();
      expect(geojson.type).toBe('FeatureCollection');
      expect(geojson.features).toHaveLength(1);
      expect(geojson.features[0].geometry).toEqual({
        type: 'Point',
        coordinates: [73.0479, 33.6844],
      });
    });

    it('allows admin to verify report and recalculates priority score', async () => {
      const token = await makeToken(ADMIN_ID, 'admin');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: ADMIN_ID, full_name: 'Admin', role: 'admin', team_id: null }],
      });

      mockClientQuery
        .mockResolvedValueOnce({
          rows: [
            {
              id: REPORT_ID,
              status: 'pending_review',
              area_id: AREA_ID,
              safety_risk_level: 3,
              traffic_importance: 5,
            },
          ],
        })
        .mockResolvedValueOnce({
          rows: [
            {
              id: REPORT_ID,
              report_code: 'RDR-2026-0002',
              verified_severity: 'critical',
              safety_risk_level: 5,
              priority_score: '100.00',
              priority_level: 'critical',
              status: 'verified',
            },
          ],
        })
        .mockResolvedValueOnce({ rows: [] });

      const res = await app.inject({
        method: 'PATCH',
        url: `/api/v1/reports/${REPORT_ID}/verify`,
        headers: { authorization: `Bearer ${token}` },
        payload: {
          action: 'verify',
          verified_severity: 'critical',
          safety_risk_level: 5,
          remarks: 'Confirmed major sinkhole near school',
        },
      });

      expect(res.statusCode).toBe(200);
      expect(res.json().priority_breakdown.total_score).toBe(100);
      expect(res.json().report.status).toBe('verified');
    });
  });

  describe('Assignments & Analytics', () => {
    it('allows supervisor to assign a verified report to an active team', async () => {
      const token = await makeToken(SUPERVISOR_ID, 'supervisor');
      mockQuery.mockResolvedValueOnce({
        rows: [{ id: SUPERVISOR_ID, full_name: 'Sup', role: 'supervisor', team_id: null }],
      });

      mockClientQuery
        .mockResolvedValueOnce({ rows: [{ id: REPORT_ID, status: 'verified' }] })
        .mockResolvedValueOnce({
          rows: [{ id: TEAM_ID, team_name: 'Alpha Road Crew', is_active: true }],
        })
        .mockResolvedValueOnce({
          rows: [
            {
              id: ASSIGNMENT_ID,
              report_id: REPORT_ID,
              team_id: TEAM_ID,
              assigned_by: SUPERVISOR_ID,
              target_date: '2026-12-10',
              notes: 'Urgent patching',
              completion_notes: null,
              assigned_at: '2026-12-05T16:10:00.000Z',
              completed_at: null,
              is_delayed: false,
            },
          ],
        })
        .mockResolvedValueOnce({ rows: [] })
        .mockResolvedValueOnce({ rows: [] });

      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/assignments',
        headers: { authorization: `Bearer ${token}` },
        payload: {
          report_id: REPORT_ID,
          team_id: TEAM_ID,
          target_date: '2026-12-10',
          notes: 'Urgent patching',
        },
      });

      expect(res.statusCode).toBe(201);
      expect(res.json()).toMatchObject({
        team_name: 'Alpha Road Crew',
        report_status: 'assigned',
        is_delayed: false,
      });
    });

    it('returns area-wise analytics summary for planner', async () => {
      const PLANNER_ID = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
      const token = await makeToken(PLANNER_ID, 'planner');
      mockQuery
        .mockResolvedValueOnce({
          rows: [{ id: PLANNER_ID, full_name: 'Planner', role: 'planner', team_id: null }],
        })
        .mockResolvedValueOnce({
          rows: [
            {
              area_id: AREA_ID,
              area_name: 'Sector F-10',
              zone_code: 'F-10',
              traffic_importance: 4,
              total_reports: 5,
              pending_review_count: 1,
              verified_count: 1,
              assigned_count: 1,
              in_progress_count: 1,
              completed_count: 1,
              rejected_duplicate_count: 0,
              open_reports: 4,
              high_priority_hotspots: 2,
              delayed_count: 1,
              avg_priority_score: 68.5,
              severity_low: 1,
              severity_medium: 2,
              severity_high: 1,
              severity_critical: 1,
            },
          ],
        })
        .mockResolvedValueOnce({
          rows: [
            {
              team_id: TEAM_ID,
              team_name: 'Alpha Road Crew',
              specialization: 'Asphalt',
              is_active: true,
              assigned_count: 1,
              in_progress_count: 1,
              completed_count: 1,
              delayed_count: 1,
            },
          ],
        });

      const res = await app.inject({
        method: 'GET',
        url: '/api/v1/analytics/areas',
        headers: { authorization: `Bearer ${token}` },
      });

      expect(res.statusCode).toBe(200);
      const body = res.json();
      expect(body.totals).toEqual({
        total_reports: 5,
        open_reports: 4,
        completed_count: 1,
        high_priority_hotspots: 2,
        delayed_count: 1,
      });
      expect(body.areas).toHaveLength(1);
      expect(body.team_workload).toHaveLength(1);
    });
  });
});
