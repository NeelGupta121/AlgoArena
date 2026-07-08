import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { SchedulerRegistry } from '@nestjs/schedule';
import request from 'supertest';
import {
  ContestStatus,
  Difficulty,
  Language,
  Role,
  SubmissionStatus,
} from '@prisma/client';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/prisma/prisma.service';

/**
 * End-to-end: dev-login(alice) -> finalize -> ratings move.
 *
 * Drives the REAL HTTP stack (JwtAuthGuard, RolesGuard, DevOnlyGuard, Glicko-2)
 * against a live Postgres — proving the seeded-ADMIN dev-login token can actually
 * call the admin-only finalize and that it shifts Glicko-2 ratings.
 *
 * Requirements:
 *   - A database reachable via DATABASE_URL (`docker compose up -d` +
 *     `npx prisma migrate deploy`  OR  `npx prisma db push`).
 *   - No `prisma db seed` needed and no Judge0 needed: the suite creates its own
 *     uniquely-namespaced fixtures (so it never collides with seeded data) and
 *     deletes them in afterAll.
 *
 * Run: `npm run test:e2e`
 */
describe('Contest finalize (e2e): dev-login -> finalize -> ratings move', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  // Unique namespace so the suite is collision-free and re-runnable.
  const ns = `e2e-${Date.now()}`;
  const aliceEmail = `${ns}-alice@algoarena.test`;
  const bobEmail = `${ns}-bob@algoarena.test`;

  let aliceId: string;
  let bobId: string;
  let contestId: string;
  let problemIds: string[] = [];
  let aliceToken: string;
  let bobToken: string;

  beforeAll(async () => {
    // Fall back to a local secret if the env doesn't provide one, so signing
    // (AuthService) and verification (JwtStrategy) agree. DATABASE_URL is still
    // required — there is no in-memory Postgres.
    process.env.JWT_ACCESS_SECRET ??= 'e2e-access-secret';
    process.env.JWT_ACCESS_TTL ??= '15m';
    process.env.JWT_REFRESH_TTL ??= '30d';

    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleRef.createNestApplication();
    // Mirror main.ts so DTO validation behaves identically.
    app.useGlobalPipes(
      new ValidationPipe({ whitelist: true, transform: true, forbidNonWhitelisted: true }),
    );
    await app.init();

    // Stop the 60s auto-finalize timer so this suite is hermetic (we finalize
    // manually and assert; we don't want the scheduler racing us).
    try {
      app.get(SchedulerRegistry).deleteInterval('contest-lifecycle');
    } catch {
      /* interval not present in this context — ignore */
    }

    prisma = app.get(PrismaService);
    await seedFixtures();
  });

  afterAll(async () => {
    await cleanup();
    await app?.close();
  });

  /** A LIVE contest with two problems; Alice solves both (rank 1), Bob one (rank 2). */
  async function seedFixtures(): Promise<void> {
    const alice = await prisma.user.create({
      data: {
        email: aliceEmail,
        handle: `${ns}-alice`,
        name: 'E2E Alice',
        googleId: `${ns}-alice`,
        role: Role.ADMIN,
      },
    });
    const bob = await prisma.user.create({
      data: {
        email: bobEmail,
        handle: `${ns}-bob`,
        name: 'E2E Bob',
        googleId: `${ns}-bob`,
        role: Role.USER,
      },
    });
    aliceId = alice.id;
    bobId = bob.id;

    const p1 = await prisma.problem.create({
      data: {
        slug: `${ns}-p1`,
        title: 'E2E P1',
        difficulty: Difficulty.EASY,
        statementMarkdown: '# p1',
        isPublished: true,
      },
    });
    const p2 = await prisma.problem.create({
      data: {
        slug: `${ns}-p2`,
        title: 'E2E P2',
        difficulty: Difficulty.MEDIUM,
        statementMarkdown: '# p2',
        isPublished: true,
      },
    });
    problemIds = [p1.id, p2.id];

    const now = Date.now();
    const contest = await prisma.contest.create({
      data: {
        slug: `${ns}-live`,
        title: 'E2E Live',
        startsAt: new Date(now - 60 * 60 * 1000), // window straddles now
        endsAt: new Date(now + 60 * 60 * 1000),
        status: ContestStatus.LIVE,
        problems: {
          create: [
            { problemId: p1.id, points: 100, ordinal: 0 },
            { problemId: p2.id, points: 200, ordinal: 1 },
          ],
        },
        participations: {
          create: [{ userId: alice.id }, { userId: bob.id }],
        },
      },
    });
    contestId = contest.id;

    // ACCEPTED, contest-tagged submissions inside the window (bypasses Judge0).
    const solvedAt = new Date(now - 30 * 60 * 1000);
    const accept = (userId: string, problemId: string) =>
      prisma.submission.create({
        data: {
          userId,
          problemId,
          contestId,
          language: Language.PYTHON,
          sourceCode: '# seeded solve',
          status: SubmissionStatus.ACCEPTED,
          passedCount: 1,
          totalCount: 1,
          createdAt: solvedAt,
        },
      });
    await accept(alice.id, p1.id);
    await accept(alice.id, p2.id); // Alice: 2 solved -> rank 1
    await accept(bob.id, p1.id); //   Bob: 1 solved  -> rank 2
  }

  /** Explicit child->parent teardown (independent of cascade rules). */
  async function cleanup(): Promise<void> {
    if (!prisma) return;
    const users = [aliceId, bobId].filter(Boolean);
    await prisma.submission.deleteMany({ where: { contestId } });
    await prisma.ratingChange.deleteMany({ where: { userId: { in: users } } });
    await prisma.rating.deleteMany({ where: { userId: { in: users } } });
    await prisma.contestParticipation.deleteMany({ where: { contestId } });
    await prisma.contestProblem.deleteMany({ where: { contestId } });
    await prisma.refreshToken.deleteMany({ where: { userId: { in: users } } });
    if (contestId) await prisma.contest.deleteMany({ where: { id: contestId } });
    if (problemIds.length) {
      await prisma.problem.deleteMany({ where: { id: { in: problemIds } } });
    }
    if (users.length) await prisma.user.deleteMany({ where: { id: { in: users } } });
  }

  const server = () => app.getHttpServer();

  it('dev-login mints a token for the seeded ADMIN and a USER', async () => {
    const a = await request(server())
      .post('/auth/dev-login')
      .send({ email: aliceEmail })
      .expect(201);
    expect(a.body.accessToken).toBeDefined();
    expect(a.body.refreshToken).toBeDefined();
    expect(a.body.user.role).toBe('ADMIN');
    aliceToken = a.body.accessToken;

    const b = await request(server())
      .post('/auth/dev-login')
      .send({ email: bobEmail })
      .expect(201);
    expect(b.body.user.role).toBe('USER');
    bobToken = b.body.accessToken;
  });

  it('rejects dev-login for an unknown email (401)', async () => {
    await request(server())
      .post('/auth/dev-login')
      .send({ email: `${ns}-nobody@algoarena.test` })
      .expect(401);
  });

  it('requires authentication to finalize (401)', async () => {
    await request(server()).post(`/contests/${contestId}/finalize`).expect(401);
  });

  it('forbids a non-admin (Bob) from finalizing (403)', async () => {
    await request(server())
      .post(`/contests/${contestId}/finalize`)
      .set('Authorization', `Bearer ${bobToken}`)
      .expect(403);
  });

  it('admin finalize ranks participants and moves Glicko-2 ratings', async () => {
    // Pre: neither user has a Rating row yet -> myRating reports the 1500 default.
    const preA = await request(server())
      .get('/ratings/me')
      .set('Authorization', `Bearer ${aliceToken}`)
      .expect(200);
    const preB = await request(server())
      .get('/ratings/me')
      .set('Authorization', `Bearer ${bobToken}`)
      .expect(200);
    expect(preA.body.rating).toBe(1500);
    expect(preB.body.rating).toBe(1500);

    // Admin (Alice) finalizes via her dev-login token.
    const res = await request(server())
      .post(`/contests/${contestId}/finalize`)
      .set('Authorization', `Bearer ${aliceToken}`)
      .expect(201);

    // Standings frozen: Alice (2 solved) rank 1, Bob (1 solved) rank 2.
    const rows = res.body as Array<{
      userId: string;
      solved: number;
      penalty: number;
      rank: number;
    }>;
    const aRow = rows.find((r) => r.userId === aliceId)!;
    const bRow = rows.find((r) => r.userId === bobId)!;
    expect(aRow.rank).toBe(1);
    expect(aRow.solved).toBe(2);
    expect(bRow.rank).toBe(2);
    expect(bRow.solved).toBe(1);

    // Ratings moved: winner up, loser down (from the 1500 default).
    const postA = await request(server())
      .get('/ratings/me')
      .set('Authorization', `Bearer ${aliceToken}`)
      .expect(200);
    const postB = await request(server())
      .get('/ratings/me')
      .set('Authorization', `Bearer ${bobToken}`)
      .expect(200);
    expect(postA.body.rating).toBeGreaterThan(1500);
    expect(postB.body.rating).toBeLessThan(1500);

    // RatingChange audit rows exist with the correct signs.
    const aChange = await prisma.ratingChange.findFirst({
      where: { userId: aliceId, contestId },
    });
    const bChange = await prisma.ratingChange.findFirst({
      where: { userId: bobId, contestId },
    });
    expect(aChange!.delta).toBeGreaterThan(0);
    expect(bChange!.delta).toBeLessThan(0);

    // Contest is now FINISHED.
    const contest = await prisma.contest.findUnique({ where: { id: contestId } });
    expect(contest!.status).toBe('FINISHED');
  });

  it('finalize is idempotent — a second call does not double-apply ratings', async () => {
    const ratingBefore = (await prisma.rating.findUnique({ where: { userId: aliceId } }))!.rating;
    const changesBefore = await prisma.ratingChange.count({ where: { contestId } });

    await request(server())
      .post(`/contests/${contestId}/finalize`)
      .set('Authorization', `Bearer ${aliceToken}`)
      .expect(201);

    const ratingAfter = (await prisma.rating.findUnique({ where: { userId: aliceId } }))!.rating;
    const changesAfter = await prisma.ratingChange.count({ where: { contestId } });
    expect(ratingAfter).toBe(ratingBefore); // unchanged
    expect(changesAfter).toBe(changesBefore); // no new RatingChange rows
  });
});
