# AlgoArena — Production Deploy Checklist

End-to-end checklist to stand up the backend (API + Postgres + self-hosted Judge0,
behind an nginx TLS edge) and ship the Flutter app pointed at it. Everything runs from
`backend/docker-compose.prod.yml`; the entrypoint applies Prisma migrations on boot.

> Var names below are the exact ones the code/compose read. Compose **fails fast** if a
> `${VAR:?}` value is unset. `NODE_ENV=production` is what makes the dev-only login 404.

---

## 0. Prerequisites
- [ ] A host with Docker + Docker Compose v2 and outbound internet for image pulls.
- [ ] **Judge0 needs privileged containers** (`isolate`/cgroups). Verify the host allows
      `privileged: true` and has cgroup v1 or the Judge0-recommended kernel settings.
- [ ] A DNS record (e.g. `api.algoarena.example`) pointing at the host.
- [ ] A TLS certificate for that domain (Let's Encrypt or corporate CA).

## 1. Secrets — generate, never commit
`.env` and `*.pem` are gitignored; keep them out of version control and image layers.
```bash
cd backend
cp .env.example .env
# strong random secrets:
openssl rand -hex 32   # -> JWT_ACCESS_SECRET
openssl rand -hex 32   # -> JWT_REFRESH_SECRET
openssl rand -hex 24   # -> POSTGRES_PASSWORD
openssl rand -hex 24   # -> JUDGE0_DB_PASSWORD (optional; overrides the 'judge0' default)
```
Required (compose won't start without them): **`POSTGRES_PASSWORD`**, **`JWT_ACCESS_SECRET`**,
**`JWT_REFRESH_SECRET`**.

> Note: access tokens are signed with `JWT_ACCESS_SECRET`; refresh tokens are opaque random
> strings stored **hashed** in the DB (so `JWT_REFRESH_SECRET` is a required-but-reserved knob
> today — set it to a strong value regardless).

## 2. Google OAuth client IDs
- [ ] Google Cloud Console → APIs & Services → **Credentials** → create OAuth client IDs for
      each platform you ship: **Web**, **Android**, **iOS** (all under the same project).
- [ ] Web client: add your web origin(s) to **Authorized JavaScript origins** (and redirect
      URIs if applicable).
- [ ] Put the IDs in `.env`:
      `GOOGLE_CLIENT_ID_WEB`, `GOOGLE_CLIENT_ID_ANDROID`, `GOOGLE_CLIENT_ID_IOS`.
      The backend accepts an ID token whose `aud` matches **any** of these.
- [ ] Set **`CORS_ORIGINS`** to your real web origin(s), comma-separated
      (e.g. `https://algoarena.example`). Leave no `localhost` in prod.

## 3. Server / DB env
- [ ] `NODE_ENV=production` — **critical**: disables `POST /auth/dev-login` (returns 404).
- [ ] `POSTGRES_USER` / `POSTGRES_DB` (defaults `algoarena`) — override if desired.
      `DATABASE_URL` is assembled by compose from these; don't hand-set it in prod.
- [ ] `JWT_ACCESS_TTL` (default `15m`) / `JWT_REFRESH_TTL` (default `30d`) — adjust to taste.

## 4. Judge0
- [ ] `JUDGE0_URL` defaults to `http://judge0-server:2358` (internal compose DNS) — leave as is
      for the bundled Judge0; only change if you run Judge0 elsewhere.
- [ ] `JUDGE0_AUTH_TOKEN` — set only if you front Judge0 with an auth token (sent as
      `X-Auth-Token`). Optional; the bundled internal Judge0 needs none.
- [ ] Judge0 (`judge0-server` + `judge0-worker` + its own Postgres/Redis) is **not published**
      to the host — the API reaches it on the internal network only.
- [ ] Language IDs are pinned in `judge0.service.ts` (Python 71 · Java 62 · C++ 54 · JS 63 ·
      Go 60). If you use a different Judge0 build, verify via `GET /languages` and adjust.

## 5. TLS edge (nginx)
- [ ] Place certs at `backend/nginx/certs/fullchain.pem` and `.../privkey.pem`
      (mounted read-only into nginx; see `backend/nginx/certs/README.md`). **Never commit them.**
- [ ] Set `server_name` in `backend/nginx/default.conf` to your real domain (currently `_`).
- [ ] nginx is the **only public entrypoint** (ports 80/443); it redirects HTTP→HTTPS,
      terminates TLS (TLSv1.2/1.3), sets HSTS + `nosniff` + `DENY` + Referrer-Policy, and
      proxies to `http://api:3000`. The API itself is `expose`-only (no host port).

## 6. Bring the stack up
```bash
cd backend
docker compose -f docker-compose.prod.yml up -d --build
docker compose -f docker-compose.prod.yml ps          # all services healthy?
docker compose -f docker-compose.prod.yml logs api | grep -i "migrate\|listening"
```
The API entrypoint runs `npx prisma migrate deploy` before starting, so the schema is applied
automatically. To load the starter curriculum (optional):
```bash
docker compose -f docker-compose.prod.yml exec api npx prisma db seed
```

## 7. Bootstrap the first ADMIN
Dev-login is disabled in prod, so seed data's Alice won't be reachable. Promote a real user:
- [ ] Sign in once via Google (creates the `User` row).
- [ ] Grant ADMIN directly, then use the in-app **Content admin → Users** screen for everyone
      else:
```bash
docker compose -f docker-compose.prod.yml exec db \
  psql -U algoarena -d algoarena -c "UPDATE \"User\" SET role='ADMIN' WHERE email='you@company.com';"
```
      (Role is embedded in the JWT — the user must log in again for it to take effect.)

## 8. Flutter app build (points at the deployed API)
The app reads `API_BASE_URL` and `GOOGLE_SERVER_CLIENT_ID` at build time; the latter must be
the **Web** client ID (used as `serverClientId` so the returned ID token's `aud` matches).
```bash
cd app
flutter build web --release \
  --dart-define=API_BASE_URL=https://api.algoarena.example \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<WEB-client-id>.apps.googleusercontent.com
# (mobile) flutter build apk / ipa with the same --dart-define values;
# configure the native Android/iOS Google client IDs per google_sign_in setup.
```

## 9. Verify
- [ ] `https://api.algoarena.example/` responds over TLS (valid cert, HTTP→HTTPS redirect works).
- [ ] Google login succeeds end-to-end from the app.
- [ ] Run a sample problem (exercises Judge0) → returns a verdict.
- [ ] `POST /auth/dev-login` returns **404** (confirms `NODE_ENV=production`).
- [ ] A non-admin hitting `/admin/*` gets **403**; an admin can author content.

## 10. Security hardening (final pass)
- [ ] No default/placeholder secrets remain (`change-me-*`, `your-*-client-id`).
- [ ] `CORS_ORIGINS` contains only real origins (no `localhost`).
- [ ] `.env` and `nginx/certs/*.pem` are **not** in git (`git status` clean; they're gitignored).
- [ ] Consider ACME/certbot for auto-renewing certs; rotate JWT + DB secrets periodically.
- [ ] Back up the `pgdata` volume (the app DB); Judge0's DB is disposable.
```

---

## Quick env reference

| Var | Required | Default | Purpose |
|---|---|---|---|
| `NODE_ENV` | yes (set to `production`) | development | `production` disables dev-login |
| `PORT` | no | 3000 | API port (internal; nginx fronts it) |
| `CORS_ORIGINS` | for real logins | — | comma-separated allowed web origins |
| `DATABASE_URL` | (compose builds it) | — | Postgres DSN |
| `POSTGRES_PASSWORD` | **yes** | — | app DB password |
| `POSTGRES_USER` / `POSTGRES_DB` | no | algoarena | app DB user/name |
| `JWT_ACCESS_SECRET` | **yes** | — | signs access JWTs |
| `JWT_REFRESH_SECRET` | **yes** | — | required by compose (reserved; refresh tokens are opaque + hashed) |
| `JWT_ACCESS_TTL` / `JWT_REFRESH_TTL` | no | 15m / 30d | token lifetimes |
| `GOOGLE_CLIENT_ID_WEB` / `_ANDROID` / `_IOS` | for real logins | — | accepted ID-token audiences |
| `JUDGE0_URL` | no | http://judge0-server:2358 | Judge0 base URL |
| `JUDGE0_AUTH_TOKEN` | no | — | `X-Auth-Token` if Judge0 is auth-fronted |
| `JUDGE0_DB_PASSWORD` | no | judge0 | Judge0's own Postgres password |

App build-time (`--dart-define`): `API_BASE_URL`, `GOOGLE_SERVER_CLIENT_ID` (= the Web client ID).
