import { nextStreak } from './streak';

describe('nextStreak', () => {
  it('starts at 1 on the first ever solve', () => {
    expect(nextStreak({ currentStreak: 0, lastActiveDay: null, today: 20000 }))
      .toEqual({ streak: 1, changed: true });
  });

  it('increments when the last active day was the previous day', () => {
    expect(nextStreak({ currentStreak: 3, lastActiveDay: 19999, today: 20000 }))
      .toEqual({ streak: 4, changed: true });
  });

  it('is a no-op when already counted today', () => {
    expect(nextStreak({ currentStreak: 5, lastActiveDay: 20000, today: 20000 }))
      .toEqual({ streak: 5, changed: false });
  });

  it('resets to 1 after a gap of more than one day', () => {
    expect(nextStreak({ currentStreak: 7, lastActiveDay: 19997, today: 20000 }))
      .toEqual({ streak: 1, changed: true });
  });
});
