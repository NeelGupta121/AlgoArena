/**
 * Pure daily-streak transition, expressed in integer "day indices" so it is
 * timezone-agnostic — the caller computes the day index in whatever zone it
 * wants (see SubmissionsService.localDayIndex, which uses the user's offset).
 *
 * A solve on a NEW day advances the streak: +1 if the last active day was
 * exactly the previous day, otherwise it resets to 1. Solving again on the same
 * day is a no-op.
 */
export interface StreakInput {
  currentStreak: number;
  lastActiveDay: number | null; // day index of last activity, or null if never
  today: number; // day index for "today"
}

export function nextStreak(input: StreakInput): { streak: number; changed: boolean } {
  const { currentStreak, lastActiveDay, today } = input;
  if (lastActiveDay === today) {
    return { streak: currentStreak, changed: false };
  }
  const continues = lastActiveDay !== null && lastActiveDay === today - 1;
  return { streak: continues ? currentStreak + 1 : 1, changed: true };
}
