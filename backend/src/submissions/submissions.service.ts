import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { Judge0Service, RunResult } from './judge0.service';
import { CreateSubmissionDto } from './dto/create-submission.dto';
import { Difficulty, ProgressStatus, SubmissionStatus } from '@prisma/client';
import { RatingsService } from '../ratings/ratings.service';
import { ContestsService } from '../contests/contests.service';
import { nextStreak } from './streak';
import { ReviewService } from '../review/review.service';

@Injectable()
export class SubmissionsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly judge: Judge0Service,
    private readonly ratings: RatingsService,
    private readonly contests: ContestsService,
    private readonly review: ReviewService,
  ) {}

  async submit(userId: string, dto: CreateSubmissionDto) {
    const problem = await this.prisma.problem.findUnique({
      where: { id: dto.problemId },
      include: { testCases: { orderBy: { ordinal: 'asc' } } },
    });
    if (!problem || !problem.isPublished) {
      throw new NotFoundException('Problem not found');
    }

    // If this problem is part of a contest the user joined and it's live now,
    // tag the submission so it counts toward contest standings.
    const contestId = await this.contests.activeContestIdForProblem(userId, problem.id);

    // Record the attempt up front (PENDING) so it exists even if the judge is slow.
    const submission = await this.prisma.submission.create({
      data: {
        userId,
        problemId: problem.id,
        language: dto.language,
        sourceCode: dto.sourceCode,
        status: SubmissionStatus.PENDING,
        totalCount: problem.testCases.length,
        contestId,
      },
    });

    const result = await this.judge.runCases(
      dto.sourceCode,
      dto.language,
      problem.testCases.map((t) => ({ input: t.input, expectedOutput: t.expectedOutput })),
      { timeLimitMs: problem.timeLimitMs, memoryLimitKb: problem.memoryLimitKb },
      { failFast: true, includeIo: false },
    );

    const updated = await this.prisma.submission.update({
      where: { id: submission.id },
      data: {
        status: result.status,
        passedCount: result.passedCount,
        totalCount: result.totalCount,
        runtimeMs: result.runtimeMs,
        memoryKb: result.memoryKb,
      },
    });

    await this.updateProgress(userId, problem, result.status, contestId != null, dto.tzOffsetMinutes ?? 0);

    return { ...updated, message: result.message };
  }

  /** Bump per-problem progress; mark SOLVED on first acceptance. */
  private async updateProgress(
    userId: string,
    problem: { id: string; difficulty: Difficulty },
    status: SubmissionStatus,
    inContest: boolean,
    tzOffsetMinutes: number,
  ) {
    const solved = status === SubmissionStatus.ACCEPTED;
    const existing = await this.prisma.userProblemProgress.findUnique({
      where: { userId_problemId: { userId, problemId: problem.id } },
    });
    const firstSolve = solved && existing?.status !== ProgressStatus.SOLVED;

    await this.prisma.userProblemProgress.upsert({
      where: { userId_problemId: { userId, problemId: problem.id } },
      update: {
        status: solved ? ProgressStatus.SOLVED : ProgressStatus.ATTEMPTED,
        ...(solved ? { solvedAt: new Date() } : {}),
      },
      create: {
        userId,
        problemId: problem.id,
        status: solved ? ProgressStatus.SOLVED : ProgressStatus.ATTEMPTED,
        solvedAt: solved ? new Date() : null,
      },
    });

    // Daily solve streak: any accepted solve keeps the streak alive (once per local day).
    if (solved) {
      await this.updateStreak(userId, tzOffsetMinutes);
    }

    // Practice rating only for non-contest first solves; contest performance is
    // rated via Glicko-2 at finalize (see ContestsService.finalize).
    if (firstSolve && !inContest) {
      await this.ratings.awardForSolve(userId, problem.difficulty);
    }
    // Spaced repetition: seed a review card the first time a problem is solved.
    if (firstSolve) {
      await this.review.seedOnSolve(userId, problem.id);
    }
  }

  /** Advance the user's daily solve streak; idempotent within a single local day. */
  private async updateStreak(userId: string, tzOffsetMinutes: number) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { streakCount: true, lastActiveDay: true },
    });
    if (!user) return;

    // "today" uses the offset in effect RIGHT NOW; lastActiveDay was frozen with the
    // offset in effect THEN. We only ever compare two stored local-day integers, so
    // travel/DST never re-interprets a past activity.
    const today = this.localDayIndex(new Date(), tzOffsetMinutes);
    const { streak, changed } = nextStreak({
      currentStreak: user.streakCount,
      lastActiveDay: user.lastActiveDay ?? null,
      today,
    });
    if (!changed) return;

    await this.prisma.user.update({
      where: { id: userId },
      data: { streakCount: streak, lastActiveDay: today, lastActiveOn: new Date() },
    });
  }

  /** Day number in the user's local zone (offset = minutes east of UTC). */
  private localDayIndex(date: Date, tzOffsetMinutes: number): number {
    return Math.floor((date.getTime() + tzOffsetMinutes * 60_000) / 86_400_000);
  }

  /**
   * Run against SAMPLE cases only — no persistence, no progress/rating impact.
   * Returns per-case input/expected/actual so users can debug before submitting.
   */
  async runSamples(userId: string, dto: CreateSubmissionDto): Promise<RunResult> {
    const problem = await this.prisma.problem.findUnique({
      where: { id: dto.problemId },
      include: { testCases: { where: { isSample: true }, orderBy: { ordinal: 'asc' } } },
    });
    if (!problem || !problem.isPublished) {
      throw new NotFoundException('Problem not found');
    }
    return this.judge.runCases(
      dto.sourceCode,
      dto.language,
      problem.testCases.map((t) => ({ input: t.input, expectedOutput: t.expectedOutput, ordinal: t.ordinal })),
      { timeLimitMs: problem.timeLimitMs, memoryLimitKb: problem.memoryLimitKb },
      { failFast: false, includeIo: true },
    );
  }

  listForUser(userId: string, problemId?: string) {
    return this.prisma.submission.findMany({
      where: { userId, ...(problemId ? { problemId } : {}) },
      orderBy: { createdAt: 'desc' },
      take: 50,
      select: {
        id: true,
        problemId: true,
        language: true,
        status: true,
        passedCount: true,
        totalCount: true,
        runtimeMs: true,
        createdAt: true,
      },
    });
  }
}
