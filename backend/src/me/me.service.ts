import { Injectable } from '@nestjs/common';
import { ProgressStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { RatingsService } from '../ratings/ratings.service';

@Injectable()
export class MeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ratings: RatingsService,
  ) {}

  /** Everything the Profile screen needs in one call. */
  async profile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { handle: true, name: true, avatarUrl: true, streakCount: true },
    });
    const rating = await this.ratings.myRating(userId);
    const solvedCount = await this.prisma.userProblemProgress.count({
      where: { userId, status: ProgressStatus.SOLVED },
    });
    const solved = await this.prisma.userProblemProgress.findMany({
      where: { userId, status: ProgressStatus.SOLVED },
      orderBy: { solvedAt: 'desc' },
      take: 50,
      include: { problem: { select: { slug: true, title: true, difficulty: true } } },
    });

    return {
      handle: user?.handle,
      name: user?.name,
      avatarUrl: user?.avatarUrl,
      streakCount: user?.streakCount ?? 0,
      rating: rating.rating,
      rank: rating.rank,
      solvedCount,
      solved: solved.map((s) => ({
        slug: s.problem.slug,
        title: s.problem.title,
        difficulty: s.problem.difficulty,
        solvedAt: s.solvedAt,
      })),
    };
  }
}
