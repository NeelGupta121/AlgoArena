-- Adds the frozen local-day-index column used by the daily solve streak, and
-- backfills it for users active before this migration so their streak survives
-- the upgrade (without it, everyone's streak would reset to 1 on their next solve).
--
-- Idempotent by design:
--   * ADD COLUMN IF NOT EXISTS  -> safe if the column was already baked into an init.
--   * backfill only touches NULL rows -> safe to re-run.

-- AlterTable
ALTER TABLE "User" ADD COLUMN IF NOT EXISTS "lastActiveDay" INTEGER;

-- Backfill in-flight streaks. The historical UTC offset per user isn't stored,
-- so we approximate the local day with the UTC day index derived from lastActiveOn
-- (day index = floor(epoch_seconds / 86400)). This is enough to preserve a running
-- streak across the upgrade; every solve afterward freezes its own zone-correct index.
UPDATE "User"
SET "lastActiveDay" = FLOOR(EXTRACT(EPOCH FROM "lastActiveOn") / 86400)::int
WHERE "lastActiveOn" IS NOT NULL
  AND "lastActiveDay" IS NULL;
