# Architecture

## Component view

```mermaid
flowchart TB
    subgraph Client["Flutter app (iOS / Android / Web)"]
        UI[UI + Riverpod]
        GSI[google_sign_in]
        API[Dio API client + JWT]
    end

    subgraph Backend["NestJS API"]
        AUTH[Auth module\nGoogle verify + JWT]
        PROB[Problems module]
        SUB[Submissions module]
        RATE[Ratings module - phase 2]
    end

    JUDGE[(Judge0\nself-hosted)]
    DB[(PostgreSQL)]
    GOOG[Google OAuth]

    GSI -->|ID token| AUTH
    AUTH -->|verify token| GOOG
    API -->|Bearer JWT| PROB
    API -->|Bearer JWT| SUB
    AUTH --- DB
    PROB --- DB
    SUB --- DB
    RATE --- DB
    SUB -->|run code| JUDGE
```

## Tech choices
| Layer | Choice | Why |
|---|---|---|
| Client | **Flutter** + Riverpod + go_router + Dio | One codebase for mobile **and** web; web is essential for real coding practice |
| Auth (client) | **google_sign_in** | Native Google consent, returns an ID token |
| API | **NestJS** (TypeScript) | Opinionated, modular, scales cleanly as features grow |
| ORM | **Prisma** | Type‑safe schema + migrations; schema *is* the data‑model doc |
| DB | **PostgreSQL** | Relational domain (users↔problems↔submissions↔ratings) |
| Judge | **Judge0** (self‑hosted) | Owned, multi‑language sandbox — see ADR‑001 |
| Session | **JWT** (access + rotating refresh) | Stateless API; refresh tokens hashed in DB |

## Google OAuth flow (login system)

```mermaid
sequenceDiagram
    participant App as Flutter app
    participant Google
    participant API as NestJS /auth/google
    participant DB as Postgres

    App->>Google: google_sign_in() → consent
    Google-->>App: Google ID token (JWT, contains sub/email/name)
    App->>API: POST /auth/google { idToken }
    API->>Google: verify ID token (google-auth-library, check aud/iss/exp)
    Google-->>API: verified claims (sub, email, name, picture)
    API->>DB: upsert User by googleId/email
    API->>DB: store hashed refresh token
    API-->>App: { accessToken (15m), refreshToken (30d), user }
    App->>App: persist tokens (secure storage)
    Note over App,API: subsequent calls send Authorization: Bearer <accessToken>
    App->>API: POST /auth/refresh { refreshToken }  (on 401)
    API-->>App: new access (+ rotated refresh) token
```

Key points:
- The **client never sends a password**; Google handles identity. We verify the ID token
  server‑side (audience = our client IDs, issuer = Google, not expired) before trusting it.
- We mint **our own** JWTs so the rest of the API is provider‑agnostic. Adding GitHub/Apple
  later = a new verify path into the same `User`/JWT machinery, no schema change.
- Refresh tokens are **rotated** and stored **hashed**; logout / compromise = revoke row.

## Deployment (target)
- **App:** app stores (iOS/Android) + static web hosting (S3+CloudFront / any CDN).
- **API:** container (ECS Fargate / Fly.io / Render) behind HTTPS; horizontal scale.
- **DB:** managed Postgres (RDS / Neon / Supabase) with automated backups.
- **Judge0:** isolated worker pool (its own subnet/security group), fronted by a queue so
  submission spikes don't take down the API. **No inbound public access to Judge0.**
- **Secrets:** env‑injected (Google client IDs/secret, JWT secret, DB URL) — never committed.

## Environments
`local` (docker compose: Postgres + Judge0) → `staging` → `prod`. Prisma migrations gate
every deploy.

## Cross‑cutting
- **Observability:** structured logs, request tracing, judge latency + queue‑depth metrics.
- **Security:** input validation (class‑validator DTOs), per‑user rate limits on `/submissions`,
  CORS locked to app origins, sandboxed judge (ADR‑001).
- **Testing:** unit (services) + e2e (auth + submit flow) + judge integration smoke test.
