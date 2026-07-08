#!/bin/sh
set -e

echo "[entrypoint] Applying Prisma migrations (migrate deploy)..."
npx prisma migrate deploy

echo "[entrypoint] Starting AlgoArena API on port ${PORT:-3000}..."
exec node dist/main
