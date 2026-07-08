import { Injectable, NotFoundException, Logger } from '@nestjs/common';
import { ContestStatus, SubmissionStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { glicko2Update } from '../ratings/glicko2';

export interface StandingRow {
  userId: string;
  handle: string;
  name: string;
  solved: number;
  penalty: number;
  rank: number;
}

@Injectable()
export class ContestsService {
  private readonly logger = new Logger(ContestsService.name);

  constructor(private readonly prisma: PrismaService) {}

  list() {
    return this.prisma.contest.findMany({
      where: {
        status: { in: [ContestStatus.SCHEDULED, ContestStatus.LIVE, ContestStatus.FINISHED] },
      },
      orderBy: { startsAt: 'desc' },
      select: {
        id: true, slug: true, title: true, startsAt: true, endsAt: true, status: true,
        _count: { select: { problems: true, participations: true } },
      },
    });
  }

  async getBySlug(slug: string) {
    const contest = await this.prisma.contest.findUnique({
      where: { slug },
      include: {
        problems: {
          orderBy: { ordinal: 'asc' },
          include: { problem: { select: { slug: true, title: true, difficulty: true } } },
        },
      },
    });
    if (!contest) throw new NotFoundException('Contest not found');
    return contest;
  }

  join(userId: string, contestId: string) {
    return this.prisma.contestParticipation.upsert({
      where: { contestId_userId: { contestId, userId } },
      update: {},
      create: { contestId, userId },
    });
  }

  /**
   * The contest a submission to [problemId] by [userId] should count toward: one
   * currently inside its time window, containing the problem, that the user joined.
   */
  async activeContestIdForProblem(userId: string, problemId: string): Promise<string | null> {
    const now = new Date();
    const cp = await this.prisma.contestProblem.findFirst({
      where: {
        problemId,
        contest: {
          startsAt: { lte: now },
          endsAt: { gte: now },
          participations: { some: { userId } },
        },
      },
      select: { contestId: true },
    });
    return cp?.contestId ?? null;
  }

  async standingsBySlug(slug: string): Promise<StandingRow[]> {
    const contest = await this.prisma.contest.findUnique({ where: { slug }, select: { id: true } });
    if (!contest) throw new NotFoundException('Contest not found');
    return this.standings(contest.id);
  }

  /**
   * ICPC-style standings from contest-tagged submissions. Rank by (#solved desc,
   * penalty asc). Penalty per solved problem = minutes(start -> first accept)
   * + 20 * (wrong attempts before the accept). Computed on demand — no counters
   * to keep in sync, so live and final standings use the same code path.
   */
  async standings(contestId: string): Promise<StandingRow[]> {
    const contest = await this.prisma.contest.findUnique({
      where: { id: contestId },
      include: {
        problems: { select: { problemId: true } },
        participations: { include: { user: { select: { handle: true, name: true } } } },
      },
    });
    if (!contest) throw new NotFoundException('Contest not found');

    const start = contest.startsAt.getTime();
    const problemIds = new Set(contest.problems.map((p) => p.problemId));

    const subs = await this.prisma.submission.findMany({
      where: { contestId },
      orderBy: { createdAt: 'asc' },
      select: { userId: true, problemId: true, status: true, createdAt: true },
    });

    type PState = { solvedAt: number | null; wrong: number };
    const users = new Map<string, Map<string, PState>>();
    const stateFor = (userId: string, problemId: string): PState => {
      let byProblem = users.get(userId);
      if (!byProblem) {
        byProblem = new Map();
        users.set(userId, byProblem);
      }
      let st = byProblem.get(problemId);
      if (!st) {
        st = { solvedAt: null, wrong: 0 };
        byProblem.set(problemId, st);
      }
      return st;
    };

    for (const sub of subs) {
      if (!problemIds.has(sub.problemId)) continue;
      const st = stateFor(sub.userId, sub.problemId);
      if (st.solvedAt !== null) continue; // already solved
      if (sub.status === SubmissionStatus.ACCEPTED) {
        st.solvedAt = sub.createdAt.getTime();
      } else {
        st.wrong += 1;
      }
    }

    const rows: StandingRow[] = contest.participations.map((p) => {
      const byProblem = users.get(p.userId);
      let solved = 0;
      let penalty = 0;
      if (byProblem) {
        for (const st of byProblem.values()) {
          if (st.solvedAt !== null) {
            solved += 1;
            penalty += Math.floor((st.solvedAt - start) / 60000) + 20 * st.wrong;
          }
        }
      }
      return { userId: p.userId, handle: p.user.handle, name: p.user.name, solved, penalty, rank: 0 };
    });

    rows.sort((a, b) => b.solved - a.solved || a.penalty - b.penalty);
    rows.forEach((r, i) => {
      r.rank = i + 1;
    });
    return rows;
  }

  /** Freeze standings, persist ranks, mark FINISHED, and apply Glicko-2 deltas. */
  async finalize(contestId: string): Promise<StandingRow[]> {
    const rows = await this.standings(contestId);

    for (const r of rows) {
      await this.prisma.contestParticipation.update({
        where: { contestId_userId: { contestId, userId: r.userId } },
        data: { score: r.solved, penalty: r.penalty, rank: r.rank, finishedAt: new Date() },
      });
    }
    // Apply ratings BEFORE flipping status so a mid-way crash stays retryable
    // (the contest remains non-FINISHED and gets picked up again). applyRatings
    // is itself idempotent (guards on existing RatingChange rows).
    await this.applyRatings(contestId, rows);
    await this.prisma.contest.update({
      where: { id: contestId },
      data: { status: ContestStatus.FINISHED },
    });
    return rows;
  }

  /**
   * Promote started contests to LIVE and finalize any past endsAt. Driven by
   * ContestsScheduler on a timer. Returns the slugs finalized this pass.
   * NOTE: single-instance assumption — a multi-instance deployment needs a lock
   * (e.g. SELECT ... FOR UPDATE SKIP LOCKED) so two schedulers don't both finalize.
   */
  async finalizeDue(): Promise<string[]> {
    const now = new Date();

    // Started but not yet marked live.
    await this.prisma.contest.updateMany({
      where: { status: ContestStatus.SCHEDULED, startsAt: { lte: now }, endsAt: { gt: now } },
      data: { status: ContestStatus.LIVE },
    });

    // Ended but not yet finalized.
    const due = await this.prisma.contest.findMany({
      where: {
        status: { in: [ContestStatus.SCHEDULED, ContestStatus.LIVE] },
        endsAt: { lte: now },
      },
      select: { id: true, slug: true },
    });

    const finalized: string[] = [];
    for (const c of due) {
      try {
        await this.finalize(c.id);
        finalized.push(c.slug);
      } catch (e) {
        this.logger.error(`Auto-finalize failed for ${c.slug}: ${(e as Error).message}`);
      }
    }
    return finalized;
  }

  /** One rating period: every participant plays every other (win/draw/loss by rank). */
  private async applyRatings(contestId: string, rows: StandingRow[]) {
    if (rows.length < 2) return;

    // Idempotency: never apply contest ratings twice (safe under finalize retries).
    const alreadyRated = await this.prisma.ratingChange.count({ where: { contestId } });
    if (alreadyRated > 0) return;

    const userIds = rows.map((r) => r.userId);
    const existing = await this.prisma.rating.findMany({ where: { userId: { in: userIds } } });
    const pre = new Map(existing.map((r) => [r.userId, r]));
    const glickoOf = (userId: string) =>
      pre.get(userId) ?? { rating: 1500, deviation: 350, volatility: 0.06 };

    for (const p of rows) {
      const player = glickoOf(p.userId);
      const games = rows
        .filter((o) => o.userId !== p.userId)
        .map((o) => {
          const opp = glickoOf(o.userId);
          const score = p.rank < o.rank ? 1 : p.rank === o.rank ? 0.5 : 0;
          return { rating: opp.rating, rd: opp.deviation, score };
        });

      const next = glicko2Update(
        { rating: player.rating, rd: player.deviation, vol: player.volatility },
        games,
      );
      const oldRating = player.rating;

      await this.prisma.$transaction([
        this.prisma.rating.upsert({
          where: { userId: p.userId },
          update: { rating: next.rating, deviation: next.rd, volatility: next.vol },
          create: { userId: p.userId, rating: next.rating, deviation: next.rd, volatility: next.vol },
        }),
        this.prisma.ratingChange.create({
          data: {
            userId: p.userId,
            contestId,
            oldRating,
            newRating: next.rating,
            delta: next.rating - oldRating,
          },
        }),
      ]);
    }
  }
}
