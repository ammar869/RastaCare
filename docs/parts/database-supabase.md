# Part 4: Database — Supabase PostgreSQL & PostGIS

## 1. Responsibilities
Designed by the Database Developer (**Alyan Khan**), Supabase PostgreSQL (+ PostGIS) stores all RDRPS entities: users, areas, road segments, defect reports, priority assessments, repair teams, assignments, status history, and photo metadata.

## 2. Entity-Relationship Model

```mermaid
erDiagram
    PROFILES ||--o{ ROAD_REPORTS : submits
    AREAS ||--o{ ROAD_REPORTS : contains
    ROAD_SEGMENTS ||--o{ ROAD_REPORTS : located_on
    ROAD_REPORTS ||--o{ REPORT_PHOTOS : has
    ROAD_REPORTS ||--o{ STATUS_HISTORY : logs
    REPAIR_TEAMS ||--o{ PROFILES : includes
    REPAIR_TEAMS ||--o{ REPAIR_ASSIGNMENTS : receives
    ROAD_REPORTS ||--o| REPAIR_ASSIGNMENTS : assigned_via

    PROFILES {
        uuid id PK
        text full_name
        text role
        uuid team_id FK
        text phone
        timestamptz created_at
    }
    AREAS {
        uuid id PK
        text name
        text zone_code
        int traffic_importance
    }
    ROAD_REPORTS {
        uuid id PK
        text report_code UK
        uuid reporter_id FK
        uuid area_id FK
        uuid road_segment_id FK
        uuid duplicate_of_id FK
        text road_name
        text category
        text reporter_severity
        text verified_severity
        numeric priority_score
        text priority_level
        text status
        geography location
        text description
        timestamptz created_at
    }
    REPAIR_TEAMS {
        uuid id PK
        text team_name
        text specialization
        boolean is_active
    }
    REPAIR_ASSIGNMENTS {
        uuid id PK
        uuid report_id FK
        uuid team_id FK
        uuid assigned_by FK
        date target_date
        text notes
        text completion_notes
        timestamptz assigned_at
        timestamptz completed_at
    }
    STATUS_HISTORY {
        bigserial id PK
        uuid report_id FK
        uuid changed_by FK
        text old_status
        text new_status
        text remarks
        timestamptz created_at
    }
```

## 3. Core Schema DDL (PostgreSQL + PostGIS)

```sql
CREATE EXTENSION IF NOT EXISTS postgis;

-- Municipal / Campus Areas for area-wise summaries and traffic weighting
CREATE TABLE public.areas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    zone_code TEXT NOT NULL,
    traffic_importance INTEGER NOT NULL DEFAULT 2 CHECK (traffic_importance BETWEEN 1 AND 5),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Repair Teams
CREATE TABLE public.repair_teams (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    team_name TEXT NOT NULL UNIQUE,
    specialization TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- User profiles linked 1:1 to Supabase auth.users
CREATE TABLE public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('citizen', 'admin', 'supervisor', 'crew', 'planner')) DEFAULT 'citizen',
    team_id UUID REFERENCES public.repair_teams(id),
    phone TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Optional OSM road segments for snapping & condition tracking
CREATE TABLE public.road_segments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    osm_way_id BIGINT UNIQUE,
    area_id UUID REFERENCES public.areas(id),
    road_name TEXT,
    road_class TEXT NOT NULL DEFAULT 'residential',
    geom GEOMETRY(LineString, 4326) NOT NULL,
    condition_score INTEGER NOT NULL DEFAULT 100 CHECK (condition_score BETWEEN 0 AND 100),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_road_segments_geom ON public.road_segments USING GIST (geom);

-- Sequence for human-friendly unique Report IDs (e.g., RDR-2026-0001)
CREATE SEQUENCE IF NOT EXISTS public.report_code_seq START 1;

-- Core Road Damage Reports
CREATE TABLE public.road_reports (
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

CREATE INDEX idx_road_reports_location ON public.road_reports USING GIST (location);
CREATE INDEX idx_road_reports_area_status ON public.road_reports (area_id, status, priority_level);

-- Repair Assignments linking verified reports to repair teams
CREATE TABLE public.repair_assignments (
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

CREATE INDEX idx_assignments_team_target ON public.repair_assignments (team_id, target_date);

-- Photo metadata referencing Supabase Storage (optional on submission, supported on completion)
CREATE TABLE public.report_photos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id UUID NOT NULL REFERENCES public.road_reports(id) ON DELETE CASCADE,
    storage_path TEXT NOT NULL,
    photo_type TEXT NOT NULL CHECK (photo_type IN ('damage', 'repair_proof')),
    uploaded_by UUID NOT NULL REFERENCES public.profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Status transition history for accountability & auditability
CREATE TABLE public.status_history (
    id BIGSERIAL PRIMARY KEY,
    report_id UUID NOT NULL REFERENCES public.road_reports(id) ON DELETE CASCADE,
    changed_by UUID NOT NULL REFERENCES public.profiles(id),
    old_status TEXT,
    new_status TEXT NOT NULL,
    remarks TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

## 4. Row-Level Security (RLS) Strategy
RLS is enabled on all `public` tables:
- `areas` & `repair_teams`: Readable by authenticated users; modifiable only by `admin`.
- `profiles`: Users can read their own profile; `admin` and `supervisor` can read team member profiles.
- `road_reports`: Authenticated users can read non-rejected reports; citizens can view all reports they submitted (`reporter_id = auth.uid()`).
- `repair_assignments`: Repair team members (`crew`) can read assignments matching their `team_id`; `admin`, `supervisor`, and `planner` can read all.
- `status_history`: Readable by authenticated users for visible reports; insert-only via backend service.

## 5. Migrations & Seed Data
- All schema changes live under `supabase/migrations/` generated via `supabase migration new <name>`.
- `supabase/seed.sql` seeds sample areas (e.g., Sector/Zone entries with traffic importance), sample repair teams, and demo test reports for PBL evaluation.
