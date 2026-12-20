# Part 1: Frontend — Flutter Application

## 1. Responsibilities
The Flutter application provides a unified, responsive interface for mobile (Android/iOS) and desktop/browser screens across all five RDRPS stakeholder roles.

Key responsibilities:
- Authenticate users via `supabase_flutter`.
- Render interactive OpenStreetMap views and defect pins via MapLibre (`maplibre_gl`), while also supporting manual road name and area entry so reports never depend exclusively on live GPS.
- Capture and compress optional defect or repair-proof photos.
- Display transparent priority scores, status timelines, assignment controls, and area-wise maintenance dashboards.

## 2. Recommended Flutter Module Structure

```text
mobile/lib/
├── main.dart
├── app/
│   ├── router.dart              # Role-aware routes (go_router)
│   ├── theme.dart               # Severity & priority color tokens
│   └── providers.dart           # Riverpod dependency injection
├── core/
│   ├── network/
│   │   ├── api_client.dart      # Dio client with Supabase JWT interceptor
│   │   └── connectivity.dart    # Network listener
│   ├── storage/
│   │   └── offline_queue.dart   # Drift local queue for offline drafts
│   └── utils/
│       ├── image_compressor.dart
│       └── location_service.dart
├── features/
│   ├── auth/                    # Sign-in, registration, role hydration
│   ├── map/                     # MapLibre OSM view, clusters, pin picker
│   ├── reports/                 # Report submission wizard, My Reports, detail timeline
│   ├── admin_triage/            # Verify severity, safety risk, reject/duplicate
│   ├── assignments/             # Supervisor dispatch + Crew task updates & delay alerts
│   └── analytics/               # Area-wise maintenance summary dashboard
└── shared/
    └── widgets/                 # Priority badge, status stepper, photo viewer
```

## 3. Key Packages

| Capability | Package | Purpose |
| :--- | :--- | :--- |
| **Map Rendering** | `maplibre_gl` | OpenStreetMap rendering, GeoJSON sources, clustering, pin picking |
| **State Management** | `flutter_riverpod` | Async state, filtering, and role-based UI scoping |
| **Navigation** | `go_router` | Deep links to report IDs (`RDR-2026-XXXX`) and role guards |
| **HTTP Client** | `dio` | JWT injection and error handling against TypeScript API |
| **Auth** | `supabase_flutter` | Supabase authentication & session management |
| **Location** | `geolocator` | Optional GPS pre-fill (fallback to manual area/road input) |
| **Media** | `image_picker`, `flutter_image_compress` | Optional photo capture compressed to `<= 800 KB` |
| **Offline Persistence** | `drift` | Local draft queue for areas with poor connectivity |

## 4. Role-Based UI Flows

### 4.1 Citizen / Commuter Flow
1. **Report Damage Form**:
   - Select **Area** and enter **Road / Street Name** (optionally pick exact pin on MapLibre).
   - Choose **Category** (`Pothole`, `Crack`, `Broken Edge`, `Uneven Surface`, `Flooding`, `Signage`, `Other`) and **Severity** (`Low`, `Medium`, `High`, `Critical`).
   - Add **Description** and **Optional Photo**.
   - Receive unique **Report ID** (e.g., `RDR-2026-0042`) upon submission.
2. **My Reports & Map View**: View status stepper (`Pending Review` -> `Verified` -> `Assigned` -> `In Progress` -> `Completed` or `Rejected / Duplicate`).

### 4.2 Municipal Administrator Flow
1. **Verification Queue**: Inspect `Pending Review` reports, check nearby duplicate suggestions, confirm or adjust severity, set safety risk level (`1–5`), and verify or mark `Rejected / Duplicate`.
2. **Area & User Management**: Manage areas, traffic weights, and team accounts.

### 4.3 Road Maintenance Supervisor Flow
1. **Prioritized Queue**: Ranked list of `Verified` reports sorted by **Priority Score** (`Critical` -> `Low`).
2. **Assign Repair Team**: Select a team, set target completion date, and add dispatch notes.
3. **Delay Monitor**: Highlight assignments past `target_date` that are not `Completed`.

### 4.4 Repair Team Member Flow
1. **My Team Tasks**: Map and list of `Assigned` / `In Progress` repairs with target dates.
2. **Progress Update**: Transition `Assigned` -> `In Progress` -> `Completed`, add completion notes, and upload optional repair proof photo.

### 4.5 Planning / Management Staff Flow
1. **Area-Wise Maintenance Dashboard**: Cards and charts showing open vs. completed counts, high-priority locations, severity distribution, and workload per repair team.
