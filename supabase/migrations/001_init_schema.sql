-- RDRPS Core Schema Migration (PostgreSQL + PostGIS)
-- Based on docs/parts/database-supabase.md

CREATE EXTENSION IF NOT EXISTS postgis;

-- 1. Municipal / Campus Areas for area-wise summaries and traffic weighting
CREATE TABLE IF NOT EXISTS public.areas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    zone_code TEXT NOT NULL,
    traffic_importance INTEGER NOT NULL DEFAULT 2 CHECK (traffic_importance BETWEEN 1 AND 5),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Repair Teams
CREATE TABLE IF NOT EXISTS public.repair_teams (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    team_name TEXT NOT NULL UNIQUE,
    specialization TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. User profiles linked 1:1 to Supabase auth.users
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('citizen', 'admin', 'supervisor', 'crew', 'planner')) DEFAULT 'citizen',
    team_id UUID REFERENCES public.repair_teams(id),
    phone TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Optional OSM road segments for snapping & condition tracking
CREATE TABLE IF NOT EXISTS public.road_segments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    osm_way_id BIGINT UNIQUE,
    area_id UUID REFERENCES public.areas(id),
    road_name TEXT,
    road_class TEXT NOT NULL DEFAULT 'residential',
    geom GEOMETRY(LineString, 4326) NOT NULL,
    condition_score INTEGER NOT NULL DEFAULT 100 CHECK (condition_score BETWEEN 0 AND 100),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_road_segments_geom ON public.road_segments USING GIST (geom);

-- 5. Sequence for human-friendly unique Report IDs (e.g., RDR-2026-0001)
CREATE SEQUENCE IF NOT EXISTS public.report_code_seq START 1;

-- 6. Core Road Damage Reports
CREATE TABLE IF NOT EXISTS public.road_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_code TEXT NOT NULL UNIQUE DEFAULT ('RDR-2026-' || LPAD(nextval('public.report_code_seq')::TEXT, 4, '0')),
    reporter_id UUID NOT NULL REFERENCES public.profiles(id),
    area_id UUID NOT NULL REFERENCES public.areas(id),
    road_segment_id UUID REFERENCES public.road_segments(id),
    duplicate_of_id UUID REFERENCES public.road_reports(id),
    road_name TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN ('pothole', 'crack', 'broken_edge', 'uneven_surface', 'flooding', 'signage', 'other')),
    reporter_severity TEXT NOT NULL CHECK (reporter_severity IN ('low', 'medium', 'high', 'critical')),
    verified_severity TEXT CHECK (verified_severity IN ('low', 'medium', 'high', 'critical')),
    safety_risk_level INTEGER NOT NULL DEFAULT 2 CHECK (safety_risk_level BETWEEN 1 AND 5),
    priority_score NUMERIC(5,2) NOT NULL DEFAULT 0,
    priority_level TEXT NOT NULL CHECK (priority_level IN ('low', 'medium', 'high', 'critical')) DEFAULT 'low',
    status TEXT NOT NULL CHECK (status IN (
        'pending_review',
        'verified',
        'assigned',
        'in_progress',
        'completed',
        'rejected_duplicate'
    )) DEFAULT 'pending_review',
    location GEOGRAPHY(Point, 4326),
    description TEXT NOT NULL,
    confirmation_count INTEGER NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_road_reports_location ON public.road_reports USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_road_reports_area_status ON public.road_reports (area_id, status, priority_level);

-- 7. Repair Assignments linking verified reports to repair teams
CREATE TABLE IF NOT EXISTS public.repair_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id UUID NOT NULL UNIQUE REFERENCES public.road_reports(id) ON DELETE CASCADE,
    team_id UUID NOT NULL REFERENCES public.repair_teams(id),
    assigned_by UUID NOT NULL REFERENCES public.profiles(id),
    target_date DATE NOT NULL,
    notes TEXT,
    completion_notes TEXT,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_assignments_team_target ON public.repair_assignments (team_id, target_date);

-- 8. Photo metadata referencing Supabase Storage
CREATE TABLE IF NOT EXISTS public.report_photos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id UUID NOT NULL REFERENCES public.road_reports(id) ON DELETE CASCADE,
    storage_path TEXT NOT NULL,
    photo_type TEXT NOT NULL CHECK (photo_type IN ('damage', 'repair_proof')),
    uploaded_by UUID NOT NULL REFERENCES public.profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. Status transition history for accountability & auditability
CREATE TABLE IF NOT EXISTS public.status_history (
    id BIGSERIAL PRIMARY KEY,
    report_id UUID NOT NULL REFERENCES public.road_reports(id) ON DELETE CASCADE,
    changed_by UUID NOT NULL REFERENCES public.profiles(id),
    old_status TEXT,
    new_status TEXT NOT NULL,
    remarks TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. Row-Level Security (RLS)
ALTER TABLE public.areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.repair_teams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.road_segments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.road_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.repair_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.status_history ENABLE ROW LEVEL SECURITY;

-- Read policies for authenticated users
CREATE POLICY "areas_read_authenticated" ON public.areas
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "repair_teams_read_authenticated" ON public.repair_teams
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "profiles_read_own_or_staff" ON public.profiles
    FOR SELECT TO authenticated
    USING (
        id = auth.uid()
        OR EXISTS (
            SELECT 1 FROM public.profiles p
            WHERE p.id = auth.uid() AND p.role IN ('admin', 'supervisor')
        )
    );

CREATE POLICY "road_reports_read_authenticated" ON public.road_reports
    FOR SELECT TO authenticated
    USING (status <> 'rejected_duplicate' OR reporter_id = auth.uid());

CREATE POLICY "repair_assignments_read_scoped" ON public.repair_assignments
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles p
            WHERE p.id = auth.uid()
              AND (
                  p.role IN ('admin', 'supervisor', 'planner')
                  OR (p.role = 'crew' AND p.team_id = repair_assignments.team_id)
              )
        )
    );

CREATE POLICY "report_photos_read_authenticated" ON public.report_photos
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "status_history_read_authenticated" ON public.status_history
    FOR SELECT TO authenticated USING (true);
