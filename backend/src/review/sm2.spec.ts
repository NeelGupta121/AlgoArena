import { sm2 } from './sm2';

describe('sm2', () => {
  it('first "Good" (q=4) sets interval 1, reps 1, EF unchanged', () => {
    const r = sm2({ easeFactor: 2.5, intervalDays: 1, reps: 0 }, 4);
    expect(r.intervalDays).toBe(1);
    expect(r.reps).toBe(1);
    expect(r.easeFactor).toBeCloseTo(2.5, 5);
  });

  it('second "Good" jumps interval to 6', () => {
    const r = sm2({ easeFactor: 2.5, intervalDays: 1, reps: 1 }, 4);
    expect(r.intervalDays).toBe(6);
    expect(r.reps).toBe(2);
  });

  it('third "Good" multiplies by ease factor', () => {
    const r = sm2({ easeFactor: 2.5, intervalDays: 6, reps: 2 }, 4);
    expect(r.intervalDays).toBe(15); // round(6 * 2.5)
    expect(r.reps).toBe(3);
  });

  it('a lapse (q<3) resets reps + interval and lowers EF', () => {
    const r = sm2({ easeFactor: 2.5, intervalDays: 15, reps: 3 }, 1);
    expect(r.reps).toBe(0);
    expect(r.intervalDays).toBe(1);
    expect(r.easeFactor).toBeLessThan(2.5);
  });

  it('EF never drops below 1.3', () => {
    const r = sm2({ easeFactor: 1.3, intervalDays: 20, reps: 5 }, 0);
    expect(r.easeFactor).toBe(1.3);
  });
});
