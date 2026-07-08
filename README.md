# AlgoArena 🏟️

Learn Data Structures & Algorithms, practice coding problems against a real judge,
climb an independent skill‑rating ladder, and study System / Low‑Level / High‑Level
design — all in one **fun, interactive** cross‑platform app.

> Flutter (iOS / Android / Web) frontend · NestJS + Prisma + PostgreSQL backend ·
> self‑hosted Judge0 code execution · Google OAuth login.

## Repository layout

```
algoarena/
├── .github/workflows/    # CI (backend: Postgres+build+unit+e2e; flutter: analyze+test+goldens)
├── renovate.json         # Dependency updates; tracks the pinned Flutter version
├── .githooks/pre-commit  # Local golden-missing guard (enable: git config core.hooksPath .githooks)
├── docs/                 # Product + engineering design docs
│   ├── PRFAQ.md          # Press release + FAQ (the "why")
│   ├── MVP-SCOPE.md      # What ships in v1, what's deferred, phased roadmap
│   ├── DATA-MODEL.md     # Entities, ERD, relationships (mirrors Prisma schema)
│   ├── JUDGE-DECISION.md # ADR: how we handle "LeetCode problems" + code judging
│   ├── ARCHITECTURE.md   # System architecture, auth flow, deployment
│   ├── CONTENT-AUTHORING.md # Add lessons/problems/design modules (admin UI + seed)
│   └── DEPLOY.md         # Production deploy checklist (Google IDs, Judge0, secrets, TLS)
├── backend/              # NestJS API — auth, problems, submissions, ratings
│   ├── prisma/
│   │   ├── schema.prisma
│   │   └── migrations/   # 0_init → add_last_active_day (CI: prisma migrate deploy)
│   ├── src/
│   └── test/             # e2e: dev-login → finalize → ratings move
└── app/                  # Flutter client
    ├── assets/fonts/     # Bundled Inter + Space Grotesk (no runtime google_fonts)
    ├── lib/
    └── test/             # smoke_test + theme_weights_golden_test (+ goldens/)
```

## Quick start

**Backend**
```bash
cd backend
cp .env.example .env            # fill in Google client IDs, JWT secret, DB URL
docker compose up -d            # Postgres + Judge0
npm install
npx prisma migrate dev          # create schema
npm run start:dev               # API on http://localhost:3000
```

**App**
```bash
cd app
flutter pub get
flutter run -d chrome           # or an emulator / device
```

## Testing & CI

CI runs on every push / PR to `main`/`master` via `.github/workflows/backend-ci.yml`, in two parallel jobs:

- **backend** — starts a Postgres service, installs deps, `prisma generate`, `nest build`, `prisma migrate deploy`, then `npm test` (unit) + `npm run test:e2e`.
- **flutter** — sets up a pinned Flutter, `flutter pub get`, `flutter analyze`, a golden-reference guard, then `flutter test` (full suite, **goldens included**).

**Backend**
```bash
cd backend
npm test          # unit: glicko2 / streak / sm2 (pure logic)
npm run test:e2e  # e2e: contest finalize · design submit · admin CRUD (needs Postgres)
```
The e2e suites boot the real app against Postgres with uniquely-namespaced fixtures (cleaned up in `afterAll`), logging in via the dev-only `POST /auth/dev-login`. No Judge0 needed.
- `test/contest-finalize.e2e-spec.ts` — seeds a LIVE contest, finalizes as a seeded **ADMIN**, and asserts standings + Glicko-2 rating deltas + that a non-admin gets `403`.
- `test/design-submit.e2e-spec.ts` — dev-login → list → submit → asserts attempts/bestScore + append-only latest + validation/auth/404.
- `test/admin-crud.e2e-spec.ts` — full `/admin` authoring lifecycle (topics/lessons/design/problems create·read·update·delete) plus the auth gates (anon `401`, non-admin `403`) and validation/conflict edges (bad topic `400`, empty test cases `400`, duplicate slug `409`, non-empty topic delete `400`).

**App**
```bash
cd app
flutter test                                 # full suite incl. goldens
flutter test --exclude-tags golden           # skip goldens
flutter test --tags golden                   # goldens only
flutter test --tags golden --update-goldens  # regenerate reference PNGs
```
- `test/smoke_test.dart` — hermetic widget/logic tests (no network, no plugins).
- `test/theme_weights_golden_test.dart` (tagged `golden`) — pixel golden asserting **heading (Space Grotesk 700) vs body (Inter 400) render distinctly**; reference at `test/goldens/heading_vs_body.png`.

**Golden tests**
- Fonts are **bundled** (`app/assets/fonts/`, registered in `pubspec.yaml`) — no runtime `google_fonts` fetch, so themed tests are offline-safe. The golden test loads the TTFs via `FontLoader` so real weights render.
- Goldens are **engine-version-sensitive**: the reference PNG was generated with Flutter **3.24.0** on Linux, and CI pins the same version so `ubuntu-latest` renders identically.
- CI runs a guard that **fails with a clear message if a referenced golden PNG is missing**. Regenerate + commit the PNG in the same change whenever you intentionally alter the theme.

**Database migrations**
- `backend/prisma/migrations/`: `0_init` (baseline) → `20260707063900_add_last_active_day`. CI applies them with `prisma migrate deploy`.
- For a DB previously created with `prisma db push`, baseline it once so `migrate deploy` won't re-run existing DDL:
  ```bash
  npx prisma migrate resolve --applied 0_init
  npx prisma migrate resolve --applied 20260707063900_add_last_active_day
  ```

**Dependency updates (Renovate)**
- `renovate.json` tracks all dependencies plus the pinned Flutter version (via a `# renovate:` marker in the workflow). Flutter-bump PRs are labeled `golden-regen-required` with a note to regenerate goldens in the same PR — otherwise CI's golden step will fail.

**Local pre-commit hook (optional)**
- `.githooks/pre-commit` runs the same golden-missing guard locally, so a missing reference PNG is caught at commit time instead of in CI. Enable it once per clone:
  ```bash
  git config core.hooksPath .githooks
  ```

## Authoring content

Curriculum content (lessons, problems, design modules) is authored two ways, both writing
to the same tables: an in-app **admin UI** for non-developers (Profile → **Content admin**,
role-gated to `ADMIN`) backed by a role-gated `/admin` CRUD API, and the version-controlled
**`backend/prisma/seed.ts`** for developers / bulk. See **`docs/CONTENT-AUTHORING.md`** for
the full guide (how to get the ADMIN role, field conventions, the API reference, and cautions).

## Reading order for reviewers
1. `docs/PRFAQ.md` — the product bet.
2. `docs/JUDGE-DECISION.md` — the single most important technical decision.
3. `docs/MVP-SCOPE.md` — what we're actually building first.
4. `docs/DATA-MODEL.md` + `docs/ARCHITECTURE.md` — how.

## Status

**Phases 1–3 shipped** — code-complete with unit + e2e + golden tests and CI (backend · flutter · docker jobs).

**Phase 1 — Learn · Practice · Progress**
- **Learn**: 8 topics / 18 lessons, markdown lesson reader, mark-complete, per-topic progress bars, related-practice links.
- **Practice**: 11 curated problems across all topics, Run-vs-Submit against self-hosted Judge0, per-problem/language autosave drafts (local + server sync), submission history.
- **Progress**: solved tracking, daily **streak** (per-user timezone, travel-proof), **spaced-repetition** review queue (SM-2).

**Phase 2 — Compete**
- Difficulty-weighted practice rating + **leaderboard**.
- Live **contests**: ICPC-style standings from contest-tagged submissions, **Glicko-2** rating deltas on finalize (admin-only endpoint + an auto-finalize scheduler at `endsAt`).

**Phase 3 — Design**
- Interactive **HLD / LLD / System-design** modules (6 seeded): a sectioned answer editor (Requirements · API · Data model · Architecture · Scaling · Tradeoffs) with a self-scored rubric and submit history.

**Admin authoring**
- Role-gated (`ADMIN`) in-app **content-authoring UI** (Profile → **Content admin**) backed by an `/admin` CRUD API — create/edit topics, lessons, problems (with test cases / templates / tags), and design modules; changes go live with no re-seed. Includes a **Users** screen to promote/demote admins (self-lockout and last-admin protected). See `docs/CONTENT-AUTHORING.md`.

**Platform**
- Flutter app: modern themed UI (indigo→violet→pink brand, **bundled** Inter / Space Grotesk), 6-tab shell (Home / Learn / Design / Contests / Ranks / Profile), Profile screen, dark/light toggle, entrance animations, pull-to-refresh.
- Backend: NestJS + Prisma + Postgres; Google OAuth (plus a dev-only login for local/e2e), JWT access/refresh, per-user rate limits, Prisma migrations.
- Deploy: multi-stage **Dockerfile** + `docker-compose.prod.yml` (API + Postgres + Judge0) fronted by an **nginx TLS** edge.

**Not yet**: Phase 4 (scale + monetize), and the repo isn't under git yet (so CI hasn't had a first run). No real users — you still supply Google OAuth client IDs and run Judge0 for live code execution.
