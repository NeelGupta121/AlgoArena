import { Injectable } from '@nestjs/common';
import { Difficulty } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

// Difficulty-weighted points. Simple, deterministic, and fully working as an
// "independent ranking" for the MVP. Contest-driven Glicko-2 deltas come later
// (the Rating table already carries deviation/volatility for that).
const POINTS: Record<Difficulty, number> = {
  EASY: 8,
  MEDIUM: 20,
  HARD: 40,
};

@Injectable()
export class RatingsService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Award rating for a FIRST accepted solve. Idempotency is the caller's
   * responsibility — only call on a TODO/ATTEMPTED -> SOLVED transition.
   */
  async awardForSolve(userId: string, difficulty: Difficulty) {
    const delta = POINTS[difficulty];
    const current = await this.prisma.rating.findUnique({ where: { userId } });
    const oldRating = current?.rating ?? 1500;
    const newRating = oldRating + delta;

    await this.prisma.$transaction([
      this.prisma.rating.upsert({
        where: { userId },
        update: { rating: newRating },
        create: { userId, rating: newRating },
      }),
      this.prisma.ratingChange.create({
        data: { userId, oldRating, newRating, delta },
      }),
    ]);
    return { oldRating, newRating, delta };
  }

  async leaderboard(limit = 50) {
    const rows = await this.prisma.rating.findMany({
      take: limit,
      orderBy: { rating: 'desc' },
      include: { user: { select: { handle: true, name: true, avatarUrl: true } } },
    });
    return rows.map((r, i) => ({
      rank: i + 1,
      rating: Math.round(r.rating),
      handle: r.user.handle,
      name: r.user.name,
      avatarUrl: r.user.avatarUrl,
    }));
  }

  async myRating(userId: string) {
    const r = await this.prisma.rating.findUnique({ where: { userId } });
    const rating = Math.round(r?.rating ?? 1500);
    const above = r
      ? await this.prisma.rating.count({ where: { rating: { gt: r.rating } } })
      : null;
    return { rating, rank: above == null ? null : above + 1 };
  }
}
