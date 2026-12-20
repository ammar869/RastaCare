# Development Phases & Delivery Roadmap (RDRPS)

This roadmap aligns the **MCS, NUST Software Construction (PBL)** course schedule (**20 Oct – 3 Dec 2026**, final submission **3 Dec 2026**) with the modular engineering phases for the finalized **Flutter + MapLibre + OpenStreetMap + TypeScript + Supabase** stack.

```mermaid
flowchart LR
    P1["Phase 1: Inception & Requirements (20 Oct - 5 Nov)"] --> P2["Phase 2: UML, DB & UI Design (6 Nov - 20 Nov)"]
    P2 --> P3["Phase 3: Core Implementation & Integration (10 Nov - 1 Dec)"]
    P3 --> P4["Phase 4: Testing, User Manual & Demo (25 Nov - 3 Dec)"]
```

---

## Phase 1: Inception, Requirements & Stack Alignment (20 Oct – 5 Nov 2026)
**Goal**: Finalize problem scope, stakeholder workflows, requirements list, and project repository foundation.

### Deliverables
- **PBL Proposal & Requirements Specification** (Rafeeq u Zaman): Stakeholder definitions, functional & non-functional requirements, risk-prioritization rules, and evaluation criteria.
- **Repository & Environment Setup** (Haseeb Ahmad & Abdul Mohiz): Git repo initialized (`main`), `.gitignore`, folder layout (`mobile/`, `backend/`, `supabase/`, `shared/`, `docs/`), and Supabase project provisioned.
- **Stack Alignment**: Finalized architecture using **Flutter + MapLibre + OSM + TypeScript + Supabase PostgreSQL/PostGIS + Supabase Storage**.

### Exit Criteria
- Approved requirements list, shared API/data contract agreed, and local dev environment verified by all 5 members.

---

## Phase 2: UML Modeling, Database & Interface Design (6 Nov – 20 Nov 2026)
**Goal**: Complete system diagrams, relational/spatial database schema, and MapLibre/Flutter UI wireframes.

### Deliverables
- **UML Analysis & System Design** (Rafeeq u Zaman & Alyan Khan): Use-case, class, sequence, and deployment diagrams plus RDRPS status state machine (`Pending Review` -> `Verified` -> `Assigned` -> `In Progress` -> `Completed` / `Rejected / Duplicate`).
- **Database Schema & Migrations** (Alyan Khan): PostgreSQL + PostGIS DDL for `areas`, `repair_teams`, `profiles`, `road_reports`, `repair_assignments`, `report_photos`, `status_history`, RLS policies, and `supabase/seed.sql`.
- **Flutter & MapLibre Wireframes** (Ammar Hassan): Screen flows for Citizen, Admin, Supervisor, Repair Team, and Planner roles + OSM map layer styling.

### Exit Criteria
- Database migrations apply cleanly to Supabase; UML diagrams and UI wireframes reviewed by team.

---

## Phase 3: Implementation & Integration (10 Nov – 1 Dec 2026)
*Overlaps with Phase 2 design sign-off so backend, database, and UI progress in parallel.*

### Stage 3A: Core Reporting & Prioritization (10 Nov – 20 Nov)
- **TypeScript API Skeleton & Auth** (Abdul Mohiz): Fastify/Express server, Supabase JWT middleware, Zod validation, `POST /uploads/sign`.
- **Report Submission & Priority Scoring** (Abdul Mohiz): `POST /reports`, unique `RDR-2026-XXXX` ID generation, 25m PostGIS duplicate check, and transparent Priority Score calculation (`0.45*S + 0.30*T + 0.25*R`).
- **Flutter Reporting UI & MapLibre OSM View** (Ammar Hassan): Report submission form (area, road name, category, severity, optional photo, MapLibre pin), clustered OSM map feed (`GET /map/reports`).

### Stage 3B: Triage, Team Assignments & Area Reports (21 Nov – 1 Dec)
- **Admin Verification & Triage** (`PATCH /reports/:id/verify`): Confirm/adjust severity, set safety risk level, recalculate priority, mark duplicates/rejected.
- **Supervisor Dispatch & Crew Progress** (`POST /assignments`, `PATCH /assignments/:id/status`): Assign teams, set target dates, flag delayed tasks, record team completion notes & optional proof photos.
- **Area-Wise Maintenance Dashboard** (`GET /analytics/areas`): Area summaries (open vs. completed, high-priority hotspots, team workload).
- **Offline Draft Resilience** (stretch if time permits): Local draft queue in Flutter for low-connectivity field reporting.

### Exit Criteria
- Complete end-to-end RDRPS flow working against live Supabase PostgreSQL & Storage: Submit -> Verify & Prioritize -> Assign Team -> Update to Completed -> View Area-Wise Dashboard.

---

## Phase 4: Testing, Documentation & Final Demonstration (25 Nov – 3 Dec 2026)
**Goal**: Validate every evaluation criterion with sample data, capture screenshots, compile final documentation, and present the live prototype.

### Deliverables
- **Test Plan & Verification** (Haseeb Ahmad): Documented test cases covering report ID generation, severity verification, priority formula accuracy, team assignment, status transitions, delayed-task flagging, and area-wise counts.
- **Screenshots & User Manual** (Haseeb Ahmad & Rafeeq u Zaman): Step-by-step user guide for each role with annotated screenshots.
- **Final Report & Live Demo** (All 5 Members): Code freeze on `main`, sample dataset seeded, and final presentation to **Lec Fawad Khan** on **3 Dec 2026**.

### Exit Criteria
- All PBL Section 12 Success Criteria pass on seeded sample data with zero P0/P1 defects.

---

## Post-PBL Expansion Roadmap (v1.1+)
After the 3 Dec 2026 course prototype milestone, the architecture cleanly supports:
- Full OSM road-segment (`road_segments`) import & `ST_ClosestPoint` auto-snapping.
- District-wide offline MapLibre tile packs for field crews.
- Automated citizen SMS/email/push notifications on status transitions.
