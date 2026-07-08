/**
 * Glicko-2 rating system (Mark Glickman, "Example of the Glicko-2 system").
 * A rating period = one contest; each opponent is one "game" with score in {0, 0.5, 1}.
 * Pure + side-effect free so it can be unit-tested against the paper's worked example
 * (see glicko2.spec.ts).
 */

export interface Glicko {
  rating: number; // e.g. 1500
  rd: number; // rating deviation, e.g. 350
  vol: number; // volatility, e.g. 0.06
}

export interface GlickoGame {
  rating: number;
  rd: number;
  score: number; // 1 win, 0.5 draw, 0 loss
}

const SCALE = 173.7178; // Glicko-2 internal scale factor
const EPS = 1e-6;

function g(phi: number): number {
  return 1 / Math.sqrt(1 + (3 * phi * phi) / (Math.PI * Math.PI));
}

function expectation(mu: number, muj: number, phij: number): number {
  return 1 / (1 + Math.exp(-g(phij) * (mu - muj)));
}

export function glicko2Update(player: Glicko, games: GlickoGame[], tau = 0.5): Glicko {
  const phi = player.rd / SCALE;
  const sigma = player.vol;

  // Step: no games — only RD increases toward the max by the step-size.
  if (games.length === 0) {
    const phiStar = Math.sqrt(phi * phi + sigma * sigma);
    return { rating: player.rating, rd: phiStar * SCALE, vol: sigma };
  }

  const mu = (player.rating - 1500) / SCALE;

  let vInv = 0;
  let deltaSum = 0;
  for (const game of games) {
    const muj = (game.rating - 1500) / SCALE;
    const phij = game.rd / SCALE;
    const gj = g(phij);
    const ej = expectation(mu, muj, phij);
    vInv += gj * gj * ej * (1 - ej);
    deltaSum += gj * (game.score - ej);
  }
  const v = 1 / vInv;
  const delta = v * deltaSum;

  // Volatility update via the Illinois algorithm on f(x).
  const a = Math.log(sigma * sigma);
  const f = (x: number): number => {
    const ex = Math.exp(x);
    const num = ex * (delta * delta - phi * phi - v - ex);
    const den = 2 * Math.pow(phi * phi + v + ex, 2);
    return num / den - (x - a) / (tau * tau);
  };

  let A = a;
  let B: number;
  if (delta * delta > phi * phi + v) {
    B = Math.log(delta * delta - phi * phi - v);
  } else {
    let k = 1;
    while (f(a - k * tau) < 0) k += 1;
    B = a - k * tau;
  }

  let fA = f(A);
  let fB = f(B);
  while (Math.abs(B - A) > EPS) {
    const C = A + ((A - B) * fA) / (fB - fA);
    const fC = f(C);
    if (fC * fB <= 0) {
      A = B;
      fA = fB;
    } else {
      fA = fA / 2;
    }
    B = C;
    fB = fC;
  }
  const sigmaNew = Math.exp(A / 2);

  const phiStar = Math.sqrt(phi * phi + sigmaNew * sigmaNew);
  const phiNew = 1 / Math.sqrt(1 / (phiStar * phiStar) + 1 / v);
  const muNew = mu + phiNew * phiNew * deltaSum;

  return {
    rating: muNew * SCALE + 1500,
    rd: phiNew * SCALE,
    vol: sigmaNew,
  };
}
