# RDRPS Context Handoff

**Last Updated**: 2026-12-08  
**Branch**: `main`  
**Supabase Project**: `https://cbcfzgniymtdtqsszhmr.supabase.co` (`cbcfzgniymtdtqsszhmr`)

---

## 1. Current State by Layer

### A. Database & Storage (`supabase/`) — Live & Seeded
- Migrations [001_init_schema.sql](file:///d:/Collage%20Work/Road%20system/supabase/migrations/001_init_schema.sql) and [002_storage_bucket.sql](file:///d:/Collage%20Work/Road%20system/supabase/migrations/002_storage_bucket.sql) plus [seed.sql](file:///d:/Collage%20Work/Road%20system/supabase/seed.sql) have been executed on Supabase (`cbcfzgniymtdtqsszhmr`).
- Verified live contents:
  - `areas`: 9 rows (`F-6`, `F-7`, `G-10`, `I-8`, `Blue Area`, `Sector F-10`, `Sector G-11`, `MCS Campus Roads`, `Saddar Main Bazaar`)
  - `repair_teams`: 3 rows
  - `road_reports`: 6 seeded Islamabad reports (`RDR-2026-0148`, `0122`, `0091`, `0151`, `0152`, `0153`)
  - Storage bucket: `road-media` (private)
  - Demo Auth user: `citizen@rdrps.pk` / `RdrpsDemo123!` (with matching `profiles` row)

### B. TypeScript Backend (`backend/`) — Implemented & Tested Locally
- All Fastify modules (`health`, `uploads`, `areas`, `reports`, `assignments`, `prioritization`, `state-machine`) and Vitest tests are implemented.
- Local checks passed (`npm run typecheck`, `npm run lint`, `npm test` — 3 files, 19 tests passed).
- `backend/.env` (gitignored) already has `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, and `SUPABASE_JWT_SECRET`.
- **Remaining setup for live backend**: Replace `[YOUR-DATABASE-PASSWORD]` in `backend/.env` (`DATABASE_URL`) with the Postgres password, then run `npm run dev` in `backend/`.

### C. Branding & Visual Assets (`assets/branding/` & `README.md`) — Created & Wired
- **Brand Icon** ([rdrps_logo.png](file:///d:/Collage%20Work/Road%20system/assets/branding/rdrps_logo.png)): Generated via `jcode` (`-p openai` GPT image tool); 3D-tactile charcoal-slate squircle featuring a cracked road transitioning to smooth pavement, hazard-amber warning map pin inside camera-viewfinder brackets, and ascending green/amber/red priority bars.
- **Hero Banner** ([rdrps_hero.png](file:///d:/Collage%20Work/Road%20system/assets/branding/rdrps_hero.png)): Generated via `jcode` (`-p openai` GPT image tool); 16:9 Islamabad boulevard illustration (Faisal Mosque & Margalla Hills) depicting smartphone pothole scanning, GIS priority routing pins, and an active road-repair crew.
- **Wired Locations**:
  - [README.md](file:///d:/Collage%20Work/Road%20system/README.md): Hero banner and brand icon embedded at the top.
  - [pubspec.yaml](file:///d:/Collage%20Work/Road%20system/mobile/pubspec.yaml): Both assets copied to `mobile/assets/branding/` and declared under `flutter.assets`.

### D. Flutter App (`mobile/`) — Live Map, Branded Hero, 5-Tab Nav & Supabase Read Connected
- **Toolchain**: Flutter `3.50.2` (Dart `3.14.2`) installed at `C:\src\flutter` (added to User `PATH`); Web target (`mobile/web/`) enabled for Chrome preview.
- **Navigation & Screens**:
  - [citizen_hub_screen.dart](file:///d:/Collage%20Work/Road%20system/mobile/lib/features/citizen/citizen_hub_screen.dart): Full-bleed `rdrps_hero.png` hero header with gradient scrim, circular Profile/Notifications buttons, centered `rdrps_logo.png` + `RDRPS` wordmark, two-tone headline (`Safer roads start here.`), full-width `Report road damage` CTA pill, and 5-option floating pill nav (**Home**, **Map**, center **`+`**, **Community**, **Profile**).
  - [osm_map_widget.dart](file:///d:/Collage%20Work/Road%20system/mobile/lib/features/map/osm_map_widget.dart): Live MapLibre + OpenStreetMap (`https://tiles.openfreemap.org/styles/liberty`) with `OsmPinPickerMap` (for reporting) and `OsmReportsOverviewMap` (search bar, `Category | Severity | Status` filter modes, horizontal icon filter chips, custom circular icon markers).
  - [community_screen.dart](file:///d:/Collage%20Work/Road%20system/mobile/lib/features/community/community_screen.dart): **Resolved**, **Fix Together**, **Top Contributors**, and **Streaks** tabs.
  - [profile_screen.dart](file:///d:/Collage%20Work/Road%20system/mobile/lib/features/profile/profile_screen.dart): Contributor header, stats, **My Reports / Saved / Impact** tabs.
  - [report_wizard_screen.dart](file:///d:/Collage%20Work/Road%20system/mobile/lib/features/citizen/report_wizard_screen.dart): Uses `OsmPinPickerMap` and includes `Category` selection.
- **Live Data Connection**:
  - [rdrps_live_service.dart](file:///d:/Collage%20Work/Road%20system/mobile/lib/core/network/rdrps_live_service.dart): Authenticates `citizen@rdrps.pk` against Supabase Auth and fetches live `road_reports` + `areas(name)` (with fallback to `CitizenReport.samples` in tests/offline).
- **Verified Checks**:
  - `flutter test` (`mobile/test/widget_test.dart`): **3/3 passed** (re-verified after hero & branding wiring).
  - `flutter analyze lib/features/citizen/citizen_hub_screen.dart`: **0 errors** (only pre-existing `package:flutter/material.dart` deprecation info).
  - `flutter build web`: **Succeeded** (`Built build\web`).

### E. Presentation Deck (`presentation/`) — Slidev + 3D Components + MCP Ready
- **Stack**: `@slidev/cli` `53.2.1`, `three`, custom Vue 3D interactive components (`ThreeRoadStage`, `ArchitectureStack3D`, `PostgisRadar3D`, `PrioritySimulator3D`, `FlutterPhone3D`, `Tilt3DCard`, `SpeakerBadge`, `RoleOpsTabs`, `QaJumpboard`).
- **Structure**: 16 slides tailored for an 11m 30s defense before Lec Fawad Khan across all 5 members (Rafeeq, Alyan, Abdul Mohiz, Ammar, Haseeb), including speaker notes and Q&A jumpboard.
- **Live Server & MCP**: Run `npm run dev` inside `presentation/` to serve the presentation at `http://localhost:3030/`, Presenter Mode at `http://localhost:3030/presenter/`, and the Slidev MCP endpoint at `http://localhost:3030/__mcp`.

---

## 2. Known Gaps & Next Steps

1. **Add Postgres Password to `backend/.env`**: Required before running `npm run dev` in `backend/` for live API `POST`/`PATCH` routes.
2. **Wire Live Writes from Flutter**: Update `ReportWizardScreen._submit()` and `OperationsWorkspace` to call `POST /api/v1/reports`, `PATCH /api/v1/reports/:id/verify`, and `POST /api/v1/assignments` instead of modifying in-memory lists.
3. **Real Camera & GPS**: Replace the sample photo attachment modal in `ReportWizardScreen` with `image_picker` + compression + `POST /api/v1/uploads/sign` to upload into `road-media`.
4. **Clean Up Unused `b355800` Scaffold Files**: Older unused files (`lib/app/providers.dart`, `lib/app/router.dart`, `lib/core/network/api_client.dart`, `lib/features/auth/*`, `lib/features/map/map_screen.dart`, `lib/features/reports/*`, `lib/features/admin_triage/*`, `lib/features/assignments/*`) reference packages not in `pubspec.yaml` (`flutter_riverpod`, `supabase_flutter`, `dio`, `go_router`). Either wire them in or remove them so full-project `flutter analyze` is clean.

---

## 3. Quick Run Commands

```powershell
# Run Flutter app in Chrome (use F12 -> Ctrl+Shift+M for mobile view)
cd "d:\Collage Work\Road system\mobile"
flutter run -d chrome

# Run Flutter tests
flutter test

# Run TypeScript backend tests
cd "d:\Collage Work\Road system\backend"
npm test
```
