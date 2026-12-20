# Feature Timelines & PBL Schedule (RDRPS)

This document maps all **24 RDRPS features** across the **MCS, NUST Software Construction PBL schedule (20 Oct – 3 Dec 2026)**, showing owner assignments across the 5 group members, dependencies, and MVP cut-lines.

## 1. PBL Gantt Timeline (20 Oct – 3 Dec 2026)

| Activity | Dates | Primary Owner(s) | 20–29 Oct | 30 Oct–5 Nov | 6–14 Nov | 15–21 Nov | 22–28 Nov | 29 Nov–3 Dec |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Inception & Proposal** | 20–29 Oct | Rafeeq u Zaman, All | ● | | | | | |
| **Requirements & Stack Alignment** | 30 Oct–5 Nov | Rafeeq u Zaman, Haseeb Ahmad | | ● | | | | |
| **UML Analysis & System Design** | 6–20 Nov | Rafeeq u Zaman, Ammar Hassan | | ● | ● | ● | | |
| **Database & Interface Design** | 6–27 Nov | Alyan Khan, Ammar Hassan | | | ● | ● | ● | |
| **TS Backend + Flutter/MapLibre Implementation** | 10 Nov–1 Dec | Abdul Mohiz, Ammar Hassan, Alyan Khan | | | ● | ● | ● | ● |
| **Testing, Screenshots & User Manual** | 25 Nov–2 Dec | Haseeb Ahmad | | | | | ● | ● |
| **Final Report & PBL Demo** | 1–3 Dec | All 5 Members | | | | | | ● |

```mermaid
flowchart TD
    W1["20 Oct - 5 Nov: Proposal, Requirements, Git & Supabase Setup"]
    W2["6 - 14 Nov: UML Diagrams, PostGIS Schema DDL, TS & Flutter Skeletons"]
    W3["15 - 21 Nov: Report Submission, Priority Formula, MapLibre OSM Pins"]
    W4["22 - 28 Nov: Admin Verify, Team Assignment, Crew Updates, Area Dashboard"]
    W5["29 Nov - 3 Dec: QA Test Suite, Screenshots, User Guide & Final Demo"]

    W1 --> W2 --> W3 --> W4 --> W5
```

---

## 2. Feature-by-Feature Timeline Matrix

| ID | Feature | Layer(s) | Owner(s) | Target Window | Priority | Depends On |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **F-01** | Git Repo, `.gitignore`, Docs & Workspace Structure | Repo / Docs | Haseeb Ahmad, Rafeeq u Zaman | 20 Oct–5 Nov | P0 (MVP) | — |
| **F-02** | Requirements Spec & Shared API Contracts | `docs/`, `shared/` | Rafeeq u Zaman | 30 Oct–5 Nov | P0 (MVP) | F-01 |
| **F-03** | UML Diagrams (Use-Case, Class, Sequence, Deployment) | `docs/diagrams/` | Rafeeq u Zaman, Alyan Khan | 6–20 Nov | P0 (PBL) | F-02 |
| **F-04** | Supabase Auth & JWT Role Middleware | Flutter, TS, Supabase | Abdul Mohiz, Alyan Khan | 10–14 Nov | P0 (MVP) | F-01 |
| **F-05** | PostgreSQL + PostGIS Schema (`areas`, `reports`, `teams`, `assignments`, `status_history`) | `supabase/` | Alyan Khan | 6–15 Nov | P0 (MVP) | F-02 |
| **F-06** | Seed Data (`areas`, sample `repair_teams`, demo reports) | `supabase/seed.sql` | Alyan Khan | 15–18 Nov | P0 (MVP) | F-05 |
| **F-07** | MapLibre SDK + OpenStreetMap Base Map & Pin Picker | Flutter, MapLibre | Ammar Hassan | 12–18 Nov | P0 (MVP) | F-04 |
| **F-08** | Optional Photo Capture, Compression & Signed Storage Upload | Flutter, TS, Storage | Ammar Hassan, Abdul Mohiz | 15–19 Nov | P0 (MVP) | F-04, F-05 |
| **F-09** | Road Damage Reporting Form & Unique `RDR-2026-XXXX` ID | Flutter, TS, DB | Ammar Hassan, Abdul Mohiz | 15–21 Nov | P0 (MVP) | F-05, F-07, F-08 |
| **F-10** | 25m Duplicate Proximity Check (`ST_DWithin`) | TS, PostGIS | Abdul Mohiz, Alyan Khan | 18–21 Nov | P0 (MVP) | F-09 |
| **F-11** | Risk-Based Priority Scoring Engine (`0.45*S + 0.30*T + 0.25*R`) | TS Backend | Abdul Mohiz | 18–22 Nov | P0 (MVP) | F-05, F-09 |
| **F-12** | GeoJSON Map Feed (`bbox`) & Severity Clustering | Flutter, MapLibre, TS | Ammar Hassan, Abdul Mohiz | 19–24 Nov | P0 (MVP) | F-07, F-09 |
| **F-13** | Citizen "My Reports" & Status Stepper | Flutter, TS | Ammar Hassan | 20–24 Nov | P0 (MVP) | F-09 |
| **F-14** | Admin Verification Queue (Confirm/Adjust Severity, Reject/Duplicate) | Flutter, TS, DB | Ammar Hassan, Abdul Mohiz | 21–25 Nov | P0 (MVP) | F-10, F-11 |
| **F-15** | Supervisor Repair Team Assignment & Target Date | Flutter, TS, DB | Ammar Hassan, Abdul Mohiz | 22–27 Nov | P0 (MVP) | F-14 |
| **F-16** | Repair Team Task View & Progress Status Updates | Flutter, TS, DB | Ammar Hassan, Abdul Mohiz | 24–28 Nov | P0 (MVP) | F-15 |
| **F-17** | Delayed Task Flagging (`target_date < TODAY`) | TS, Flutter | Abdul Mohiz, Ammar Hassan | 25–28 Nov | P0 (MVP) | F-15 |
| **F-18** | Status Transition History (`status_history`) | TS, DB | Alyan Khan, Abdul Mohiz | 24–28 Nov | P0 (MVP) | F-05, F-16 |
| **F-19** | Area-Wise Maintenance Summary Dashboard | Flutter, TS, DB | Ammar Hassan, Abdul Mohiz | 26–30 Nov | P0 (MVP) | F-14, F-16 |
| **F-20** | Documented Test Cases & Validation Execution | `tests/`, `docs/` | Haseeb Ahmad | 25 Nov–2 Dec | P0 (PBL) | F-09..F-19 |
| **F-21** | Screenshots, User Manual & Final PBL Report | `docs/` | Haseeb Ahmad, Rafeeq u Zaman | 27 Nov–2 Dec | P0 (PBL) | F-20 |
| **F-22** | Final Integration, Bug Fixes & Demo Dry Run | All | All 5 Members | 1–3 Dec | P0 (PBL) | F-20, F-21 |
| **F-23** | OSM Road-Segment `ST_ClosestPoint` Snapping & Condition Layer | TS, PostGIS, MapLibre | Post-PBL (v1.1) | After 3 Dec | P2 (Stretch) | F-12 |
| **F-24** | Offline Draft Queue & Automated Citizen Notifications | Flutter, TS | Post-PBL (v1.1) | After 3 Dec | P2 (Stretch) | F-13, F-16 |

---

## 3. PBL Evaluation Checklist (Due 3 Dec 2026)

Every milestone aligns directly with Section 12 of the RDRPS proposal:
1. Submit a road damage report and receive a unique `RDR-2026-XXXX` ID (`F-09`).
2. Store location (area, road name, optional MapLibre pin) and severity, and verify via Admin (`F-14`).
3. Calculate the risk priority score consistently from severity, traffic importance, and safety risk (`F-11`).
4. Assign a repair team with target date and update status through completion (`F-15`, `F-16`).
5. Display accurate area-wise counts for open, prioritized, delayed, and completed reports (`F-19`).
