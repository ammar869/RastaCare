# Team Collaboration Plan & Git Branching Guide (RDRPS)

This guide defines how all **5 team members** can work at the same time across `docs/`, `shared/`, `supabase/`, `backend/`, `mobile/`, and `tests/`—pushing, reviewing, and merging into `main` without overwriting each other's files or breaking builds.

---

## 1. Repository Layout & Member Ownership

Separating the repo by layer ensures that parallel work touches distinct directories:

```text
Road system/
├── README.md
├── docs/
│   ├── architecture.md
│   ├── phases.md
│   ├── feature-timelines.md
│   ├── team-workflow.md
│   ├── diagrams/        # System & UML diagrams
│   ├── manual/          # Haseeb Ahmad (User guide, test evidence, screenshots)
│   └── parts/           # Layer specifications
├── shared/              # Rafeeq u Zaman (API contracts, sample GeoJSON, priority formula spec)
├── supabase/            # Alyan Khan (SQL migrations, PostGIS, RLS policies, seed.sql)
├── backend/             # Abdul Mohiz (TypeScript REST API, priority engine, area summaries)
├── mobile/              # Ammar Hassan (Flutter UI screens & MapLibre OSM integration)
└── tests/               # Haseeb Ahmad (End-to-end test cases, API & Flutter QA checklists)
```

### Parallel Ownership Matrix (All 5 Members)

| Member (CMS ID) | Role | Primary Folder(s) | Parallel Responsibilities |
| :--- | :--- | :--- | :--- |
| **Abdul Mohiz** (`534658`) | API & Backend Developer | `backend/` | Implement TypeScript REST API, risk priority calculation, task assignment endpoints, and signed Supabase Storage URLs |
| **Alyan Khan** (`534669`) | Database Developer | `supabase/` | Write SQL migrations (`areas`, `repair_teams`, `road_reports`, `repair_assignments`, `status_history`), PostGIS indexes, RLS policies, and `seed.sql` |
| **Ammar Hassan** (`534672`) | UI Designer & Developer | `mobile/` | Design UI flows and implement Flutter screens, MapLibre OSM integration, reporting wizard, and dashboards |
| **Haseeb Ahmad** (`510771`) | Testing & Documentation Lead | `tests/`, `docs/manual/` | Write test cases, pull latest `main` to validate PRs, capture screenshots, and compile user guide & final report |
| **Rafeeq u Zaman** (`511043`) | Project Analyst | `docs/`, `shared/` | Maintain requirements, stakeholder acceptance criteria, and JSON request/response contracts in `shared/` |

---

## 2. How Everyone Works Simultaneously Without Waiting

1. **Contract-First Sync (Day 1 of each sprint)**:
   - Rafeeq, Abdul Mohiz, and Ammar finalize endpoint payloads and field names in `shared/` and merge to `main`.
   - Once merged, all 5 members branch off `main` at the same time:
     - **Alyan Khan** builds the exact SQL tables, PostGIS indexes, & seed data in `supabase/`.
     - **Abdul Mohiz** builds the TypeScript API endpoints & priority engine in `backend/`.
     - **Ammar Hassan** builds the Flutter screens & MapLibre OSM layers in `mobile/`.
     - **Haseeb Ahmad** writes test cases in `tests/` directly from the `shared/` contract and validates completed PRs.
2. **Mock Data Bridges**:
   - Ammar's Flutter screens read mock JSON fixtures matching `shared/` while Abdul Mohiz's `backend/` endpoints are in progress, so frontend and backend never block each other.

---

## 3. Git Branching Model (Short-Lived Feature Branches)

We use **GitHub Flow**: one protected `main` branch + short-lived branches per task (1–2 days max). **Never create personal long-lived branches** like `mohiz-dev` or `ammar-work`, and **never push code directly to `main`**.

```mermaid
gitGraph
    commit id: "main: docs & setup"
    branch db/alyan-core-schema
    checkout db/alyan-core-schema
    commit id: "Alyan: postgis tables & RLS"
    checkout main
    branch feat/ammar-maplibre-ui
    checkout feat/ammar-maplibre-ui
    commit id: "Ammar: OSM map & report UI"
    checkout main
    merge db/alyan-core-schema id: "PR #1 (Squash)"
    branch feat/mohiz-report-api
    checkout feat/mohiz-report-api
    commit id: "Mohiz: POST /reports + priority"
    checkout feat/ammar-maplibre-ui
    commit id: "Ammar: rebase & severity pins"
    checkout main
    merge feat/mohiz-report-api id: "PR #2 (Squash)"
    checkout main
    merge feat/ammar-maplibre-ui id: "PR #3 (Squash)"
```

### Branch Naming Convention
Format: `<type>/<owner-or-scope>-<task>` (lowercase, hyphens only)

| Prefix | Use For | Example |
| :--- | :--- | :--- |
| `db/` | SQL migrations, PostGIS, RLS, seed data | `db/alyan-core-schema` |
| `feat/` | New Flutter screens, MapLibre, TS API endpoints | `feat/mohiz-priority-engine`, `feat/ammar-maplibre-pins` |
| `fix/` | Bug fixes found during QA | `fix/ammar-severity-filter`, `fix/mohiz-jwt-expiry` |
| `docs/` | Proposal docs, UML diagrams, user manual | `docs/haseeb-user-manual`, `docs/rafeeq-requirements` |
| `test/` | QA test suites and validation reports | `test/haseeb-report-flow-qa` |

---

## 4. Exact Daily Git Commands for Every Member

### 1. Start a New Task from Latest `main`
```bash
git checkout main
git pull origin main
git checkout -b feat/mohiz-report-api
```

### 2. Stage & Commit Only Your Task Files
```bash
git status
git add backend/src/modules/reports/
git commit -m "feat(backend): add report creation and priority calculation"
```
Use clear prefixes: `feat(...)`, `fix(...)`, `db(...)`, `docs(...)`, `test(...)`, `chore(...)`.

### 3. Sync with `main` Before Pushing (Prevents Merge Conflicts)
Whenever teammates merge PRs while you are working, update your branch cleanly before opening a PR:
```bash
git fetch origin
git rebase origin/main
```
- If Git pauses on a conflict, edit the file to keep the right changes, run `git add <file>`, then `git rebase --continue`.
- If anything feels confusing, run `git rebase --abort` to return safely to your pre-rebase state.

### 4. Push Your Branch
- First push:
  ```bash
  git push -u origin feat/mohiz-report-api
  ```
- After a `rebase` on your own feature branch (**never** use force push on `main`):
  ```bash
  git push --force-with-lease
  ```

### 5. Open Pull Request, Review & Merge
1. Open a Pull Request into `main` referencing the feature ID (e.g., `F-09`).
2. **Cross-Review Rule**:
   - Backend (`backend/`) & DB (`supabase/`) PRs: cross-reviewed between **Abdul Mohiz** and **Alyan Khan**.
   - UI (`mobile/`) & Contract (`shared/`) PRs: reviewed by **Ammar Hassan** or **Rafeeq u Zaman**.
   - Feature completion PRs: verified by **Haseeb Ahmad** against QA test cases.
3. Merge via **Squash and merge** so `main` stays clean (one commit per task).
4. Delete the merged branch and refresh local `main`:
   ```bash
   git checkout main
   git pull origin main
   git branch -d feat/mohiz-report-api
   ```

---

## 5. Rules to Prevent Merge Conflicts in This Stack

| Potential Conflict Area | Why It Happens | Team Rule |
| :--- | :--- | :--- |
| **`supabase/migrations/`** | Two people create `002_tables.sql` | Alyan owns schema migrations and generates files via `supabase migration new <name>` for unique UTC timestamps. **Never edit an already-merged migration**—add a new migration file instead. |
| **`pubspec.lock` / `package-lock.json`** | Two PRs add packages at once | Put dependency additions in a tiny `chore/` PR first, or re-run `flutter pub get` / `npm install` after rebasing on `main`. |
| **`router.dart` & `app.ts`** | Multiple features register routes in one file | Keep routes modular per feature (`reportsRoutes`, `assignmentsRoutes`, `areasRoutes`) so `app.ts` and `router.dart` only add single import lines. |
| **`README.md` / Shared Docs** | Multiple members edit docs simultaneously | Coordinate doc edits by subfolder (`docs/manual/`, `docs/diagrams/`, `shared/`). |
| **`.env` & Supabase Keys** | Accidental secret commits or overwritten local configs | `.env` is ignored in `.gitignore`. Share placeholder variables only via `.env.example`. |

---

## 6. Pre-Merge Checklist (Required Before Merging to `main`)

Before clicking **Squash and merge**, confirm:
1. Branch is rebased onto latest `origin/main` with zero conflict markers (`<<<<<<<`).
2. `backend/` passes `npm run typecheck`, `npm run lint`, and `npm test` (when code is present).
3. `mobile/` passes `flutter analyze` and `flutter test` (when code is present).
4. `supabase/` migrations apply cleanly on a fresh local reset (`supabase db reset`).
5. At least **1 teammate** has reviewed and approved the PR.
