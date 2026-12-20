# Part 3: Backend — TypeScript API Service

## 1. Responsibilities
The TypeScript backend implements RDRPS business rules, input validation, transparent risk-based priority scoring, assignment management, area-wise maintenance reporting, and spatial queries.

Key responsibilities:
- Verify Supabase JWTs and enforce RBAC (`citizen`, `admin`, `supervisor`, `crew`, `planner`).
- Generate human-friendly unique report IDs (`RDR-2026-XXXX`).
- Compute transparent **Priority Scores** (`Critical`, `High`, `Medium`, `Low`).
- Enforce the RDRPS status state machine and log every change to `status_history`.
- Flag delayed repair assignments (`target_date < CURRENT_DATE` and status not `completed`).
- Aggregate **Area-Wise Maintenance Reports** (counts by area, severity, priority, status, and team workload).

## 2. Tech Stack & Project Structure

- **Runtime**: Node.js 22 LTS + TypeScript 5.x (strict mode)
- **Framework**: Fastify (or Express) + `zod` request validation
- **Database**: `pg` / `postgres.js` for parameterized SQL & PostGIS queries
- **Storage / Auth**: `@supabase/supabase-js` (server-side service role for signed storage URLs)

```text
backend/
├── src/
│   ├── server.ts
│   ├── app.ts
│   ├── config/env.ts
│   ├── middleware/
│   │   ├── auth.ts              # Supabase JWT verification
│   │   └── requireRole.ts       # Role guard
│   ├── modules/
│   │   ├── reports/             # Report CRUD, duplicate check, GeoJSON feed
│   │   ├── prioritization/      # Rule-based risk score calculator & config
│   │   ├── assignments/         # Team assignment, progress updates, delay flags
│   │   ├── areas/               # Area management & area-wise summary reports
│   │   └── uploads/             # Signed Supabase Storage URLs
│   └── utils/
│       ├── errors.ts
│       └── geojson.ts
├── tests/                       # Vitest + Supertest integration tests
├── package.json
└── tsconfig.json
```

## 3. Core REST API Endpoints (`/api/v1`)

| Method | Endpoint | Allowed Roles | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/health` | Public | Health & PostgreSQL connectivity check |
| `POST` | `/uploads/sign` | Authenticated | Issue signed upload URL for optional damage or repair proof photo |
| `GET` | `/areas` | Authenticated | List areas with traffic importance metadata |
| `GET` | `/map/reports` | Authenticated | GeoJSON `FeatureCollection` within map `bbox` & filters |
| `POST` | `/reports` | Citizen, Admin, Supervisor | Create report (`Pending Review`), run 25m duplicate check, compute initial priority |
| `GET` | `/reports` | Authenticated | Filterable list of reports (by area, status, priority, severity, or `mine=true`) |
| `GET` | `/reports/:id` | Authenticated | Full report details, priority breakdown, assignment, photos, and `status_history` |
| `PATCH` | `/reports/:id/verify` | Admin | Confirm/adjust `verified_severity`, set `safety_risk_level`, recalculate score, mark `Verified` or `Rejected / Duplicate` |
| `POST` | `/assignments` | Admin, Supervisor | Assign a `Verified` report to a `repair_team` with `target_date` & notes (moves report to `Assigned`) |
| `GET` | `/assignments` | Supervisor, Admin, Crew | View assignments (crews see their team's tasks), including `is_delayed` flag |
| `PATCH` | `/assignments/:id/status` | Crew, Supervisor, Admin | Update progress (`in_progress` -> `completed`) with notes & optional proof photo |
| `GET` | `/analytics/areas` | Admin, Supervisor, Planner | Area-wise maintenance report: open/completed counts, high-priority hotspots, team workload, delayed count |

## 4. Risk-Based Repair Prioritization Formula

The prototype calculates a transparent `0–100` score using configurable weights (documented for authority review):

$$\text{Priority Score} = (0.45 \times S) + (0.30 \times T) + (0.25 \times R)$$

Where each factor is normalized to `0–100`:
- **$S$ (Severity Score)**: `Low = 25`, `Medium = 50`, `High = 75`, `Critical = 100` (uses `verified_severity` once verified, otherwise `reporter_severity`).
- **$T$ (Traffic Importance)**: Area/road traffic tier `1–5` mapped to `20, 40, 60, 80, 100`.
- **$R$ (Safety Risk Factor)**: Hazard exposure level `1–5` (e.g., near schools/hospitals/intersections or severe motorcycle hazard) mapped to `20, 40, 60, 80, 100`.

### Score-to-Category Mapping
- `80 – 100` -> **Critical**
- `60 – 79` -> **High**
- `35 – 59` -> **Medium**
- `0 – 34` -> **Low**

## 5. Report Status State Machine

```text
Pending Review ──► Verified ──► Assigned ──► In Progress ──► Completed
      │               │
      └───────────────┴──► Rejected / Duplicate
```

- Invalid transitions (e.g., assigning a `Pending Review` report before verification, or a Citizen attempting to mark a report `Completed`) return `409 Conflict` or `403 Forbidden`.
- Every valid transition appends an immutable row to `status_history`.
