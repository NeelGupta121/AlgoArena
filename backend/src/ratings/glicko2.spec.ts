import { glicko2Update } from './glicko2';

// Canonical worked example from Glickman's "Example of the Glicko-2 system".
// Player: r=1500, RD=200, sigma=0.06, tau=0.5 vs three opponents:
//   (1400, 30, win), (1550, 100, loss), (1700, 300, loss)
// Expected: r'≈1464.06, RD'≈151.52, sigma'≈0.05999.
describe('glicko2Update', () => {
  it('matches the paper worked example', () => {
    const result = glicko2Update(
      { rating: 1500, rd: 200, vol: 0.06 },
      [
        { rating: 1400, rd: 30, score: 1 },
        { rating: 1550, rd: 100, score: 0 },
        { rating: 1700, rd: 300, score: 0 },
      ],
      0.5,
    );
    expect(result.rating).toBeCloseTo(1464.06, 1);
    expect(result.rd).toBeCloseTo(151.52, 1);
    expect(result.vol).toBeCloseTo(0.05999, 4);
  });

  it('only inflates RD when there are no games', () => {
    const r = glicko2Update({ rating: 1500, rd: 200, vol: 0.06 }, []);
    expect(r.rating).toBe(1500);
    expect(r.rd).toBeGreaterThan(200);
    expect(r.vol).toBe(0.06);
  });
});
