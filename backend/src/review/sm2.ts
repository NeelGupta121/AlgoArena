/**
 * SuperMemo-2 (SM-2) spaced-repetition scheduler.
 * quality is 0-5 (a grade < 3 is a lapse). Returns the next card state; the
 * caller turns intervalDays into a concrete dueAt.
 */
export interface Sm2State {
  easeFactor: number; // >= 1.3, starts at 2.5
  intervalDays: number;
  reps: number; // consecutive successful reviews
}

export function sm2(state: Sm2State, quality: number): Sm2State {
  const q = Math.max(0, Math.min(5, Math.round(quality)));
  let { easeFactor, intervalDays, reps } = state;

  if (q < 3) {
    // Lapse: relearn from the start.
    reps = 0;
    intervalDays = 1;
  } else {
    if (reps === 0) intervalDays = 1;
    else if (reps === 1) intervalDays = 6;
    else intervalDays = Math.round(intervalDays * easeFactor);
    reps += 1;
  }

  easeFactor = easeFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
  if (easeFactor < 1.3) easeFactor = 1.3;

  return { easeFactor, intervalDays, reps };
}
