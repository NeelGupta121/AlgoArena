import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { sm2 } from './sm2';

const DAY_MS = 24 * 60 * 60 * 1000;

@Injectable()
export class ReviewService {
  constructor(private readonly prisma: PrismaService) {}

  /** Create a review card the first time a problem is solved (no-op if it exists). */
  async seedOnSolve(userId: string, problemId: string) {
    await this.prisma.reviewCard.upsert({
      where: { userId_problemId: { userId, problemId } },
      update: {}, // never disturb an existing schedule
      create: { userId, problemId, dueAt: new Date(Date.now() + DAY_MS) },
    });
  }

  /** Cards due for review now, oldest-due first. */
  async queue(userId: string) {
    const cards = await this.prisma.reviewCard.findMany({
      where: { userId, dueAt: { lte: new Date() } },
      orderBy: { dueAt: 'asc' },
      take: 50,
      include: { problem: { select: { slug: true, title: true, difficulty: true } } },
    });
    return cards.map((c) => ({
      problemId: c.problemId,
      slug: c.problem.slug,
      title: c.problem.title,
      difficulty: c.problem.difficulty,
      dueAt: c.dueAt,
    }));
  }

  /** Grade a review (quality 0-5) and reschedule via SM-2. */
  async grade(userId: string, problemId: string, quality: number) {
    const card = await this.prisma.reviewCard.findUnique({
      where: { userId_problemId: { userId, problemId } },
    });
    if (!card) throw new NotFoundException('Review card not found');

    const next = sm2(
      { easeFactor: card.easeFactor, intervalDays: card.intervalDays, reps: card.reps },
      quality,
    );
    const dueAt = new Date(Date.now() + next.intervalDays * DAY_MS);

    await this.prisma.reviewCard.update({
      where: { userId_problemId: { userId, problemId } },
      data: {
        easeFactor: next.easeFactor,
        intervalDays: next.intervalDays,
        reps: next.reps,
        dueAt,
      },
    });
    return { intervalDays: next.intervalDays, dueAt };
  }
}
