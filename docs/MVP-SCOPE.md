# MVP Scope & Roadmap

## Guiding principle
The idea spans four products (Learn DSA, Practice, Compete, Design). We ship **one loop
extremely well** first: **Learn → Practice → Progress**. Everything else is phased.

## MVP (v1) — "Learn + Practice + Progress"

### In scope
| Area | What ships |
|---|---|
| **Auth** | Google OAuth sign‑in → backend‑issued JWT (access + refresh). Profile with handle + avatar. |
| **Learn** | Topic tracks (Arrays → Strings → Hashing → Linked List → Stacks/Queues → Trees → Graphs → DP). Markdown lessons per topic, ordered. |
| **Practice** | Curated problem bank mapped to topics. Problem statement, constraints, starter code per language, sample + hidden test cases. In‑app code editor (web‑first). |
| **Judge** | Submit code → self‑hosted **Judge0** runs against test cases → verdict (AC/WA/TLE/MLE/RE/CE) + runtime/memory. |
| **Progress** | Per‑problem status (Todo/Attempted/Solved), per‑lesson completion, solve streak, and a **spaced‑repetition** review queue (our differentiator). |
| **Data** | PostgreSQL via Prisma. |

### Explicitly OUT of MVP (deferred)
- Contests + live leaderboards (Phase 2)
- Public skill rating / Glicko‑2 ladder (Phase 2 — schema present, not surfaced)
- System Design / LLD / HLD curriculum (Phase 3)
- Social: following, discussion, comments (Phase 3+)
- Monetization / premium tier (Phase 4)
- Non‑Google auth providers (later)

### MVP success criteria
- New user signs in with Google in < 15s.
- Can complete a lesson, open its practice problem, submit code, and get a correct verdict.
- Progress + streak + review queue persist across devices.
- p95 judge verdict latency < 8s for a typical problem.

## Phased roadmap

### Phase 1 — MVP (Learn + Practice + Progress)  ← we are here
Auth, curriculum content model, problem solving with Judge0, progress + spaced repetition.

### Phase 2 — Compete (the "independent ranking system")
- Contest engine (scheduled, timed, sealed judge).
- **Glicko‑2** rating updated from contests + first‑solve difficulty.
- Global + topic leaderboards, rating history graph.
- Anti‑cheat: submission fingerprinting, rate limits, duplicate detection.

### Phase 3 — Design (HLD / LLD / System Design)
- Design modules with interactive mechanics:
  - **LLD:** class‑diagram / API‑contract exercises, pattern drills.
  - **HLD/System Design:** drag‑and‑drop architecture canvas, guided trade‑off prompts
    (CAP, sharding, caching, queues), worked case studies (URL shortener, feed, chat…).
- Rubric‑based self/AI review of design answers.

### Phase 4 — Scale & Sustain
- Infra hardening + autoscaling for the judge (queue + worker pool).
- Cost controls, observability, abuse protection.
- Content authoring pipeline / CMS for non‑engineers.
- Monetization (premium tier), analytics‑driven retention loop.

## Team‑of‑one build order (concrete first tasks)
1. Backend: Google auth end‑to‑end + `User`/`RefreshToken` (DONE in scaffold).
2. Backend: `Topic`/`Lesson`/`Problem`/`TestCase` models + read APIs (scaffolded).
3. Backend: `POST /submissions` → Judge0 → persist verdict (Judge0 service scaffolded).
4. App: Google sign‑in + token storage (DONE in scaffold) → home → topic list.
5. App: problem screen + code editor (web) + submit + verdict.
6. Progress + streak + spaced‑repetition review queue.
7. Seed 30–50 quality problems across the first 4 topics. **(Content = the real work.)**
