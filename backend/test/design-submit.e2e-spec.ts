import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { SchedulerRegistry } from '@nestjs/schedule';
import request from 'supertest';
import { DesignType } from '@prisma/client';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/prisma/prisma.service';

/**
 * End-to-end: dev-login -> GET /design -> submit -> attempts/bestScore update.
 *
 * Drives the real HTTP stack (JwtAuthGuard + DevOnlyGuard + DesignModule)
 * against a live Postgres. Proves list/get/submit round-trip, that the
 * append-only submission log surfaces the latest attempt, that bestScore is the
 * max self-score, and that validation/auth/404 behave.
 *
 * Requirements: DATABASE_URL reachable (docker compose up -d + prisma migrate
 * deploy / db push). No seed, no Judge0. Fixtures are uniquely namespaced and
 * deleted in afterAll.  Run: `npm run test:e2e`
 */
describe('Design submit (e2e): dev-login -> list -> submit -> progress', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  const ns = `e2e-${Date.now()}`;
  const email = `${ns}-designer@algoarena.test`;
  const slug = `${ns}-hld-url-shortener`;

  let userId: string;
  let moduleId: string;
  let token: string;

  const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

  beforeAll(async () => {
    process.env.JWT_ACCESS_SECRET ??= 'e2e-access-secret';
    process.env.JWT_ACCESS_TTL ??= '15m';
    process.env.JWT_REFRESH_TTL ??= '30d';

    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = moduleRef.createNestApplication();
    app.useGlobalPipes(
      new ValidationPipe({ whitelist: true, transform: true, forbidNonWhitelisted: true }),
    );
    await app.init();

    // Hermetic: stop the contest scheduler so it can't touch shared data mid-run.
    try {
      app.get(SchedulerRegistry).deleteInterval('contest-lifecycle');
    } catch {
      /* not registered here — ignore */
    }

    prisma = app.get(PrismaService);
    await seedFixtures();
  });

  afterAll(async () => {
    await cleanup();
    await app?.close();
  });

  async function seedFixtures(): Promise<void> {
    const user = await prisma.user.create({
      data: {
        email,
        handle: `${ns}-designer`,
        name: 'E2E Designer',
        googleId: `${ns}-designer`,
      },
    });
    userId = user.id;

    const mod = await prisma.designModule.create({
      data: {
        slug,
        title: 'E2E Design a URL Shortener',
        type: DesignType.HLD,
        contentMarkdown: '# Briefing\n\nDesign a URL shortener.',
        order: 999,
      },
    });
    moduleId = mod.id;
  }

  async function cleanup(): Promise<void> {
    if (!prisma) return;
    await prisma.designSubmission.deleteMany({ where: { userId } });
    if (moduleId) await prisma.designModule.deleteMany({ where: { id: moduleId } });
    await prisma.refreshToken.deleteMany({ where: { userId } });
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
  }

  const server = () => app.getHttpServer();
  const auth = () => ({ Authorization: `Bearer ${token}` });

  const answer = (rubricAll: boolean) => ({
    requirements: 'Functional: shorten + redirect. NFR: read-heavy, low latency.',
    api: 'POST /shorten -> {shortUrl}; GET /:alias -> 302',
    dataModel: 'alias(PK) -> longUrl, createdAt',
    architecture: 'LB -> stateless API -> KGS -> partitioned KV + cache',
    scaling: 'Shard by alias; cache hot aliases; KGS avoids collisions',
    tradeoffs: 'counter+base62 vs hash; 301 vs 302',
    rubric: { c0: true, c1: rubricAll, c2: true, c3: true, c4: true, c5: rubricAll, c6: true },
  });

  it('mints a dev-login token for the seeded user', async () => {
    const res = await request(server())
      .post('/auth/dev-login')
      .send({ email })
      .expect(201);
    expect(res.body.accessToken).toBeDefined();
    token = res.body.accessToken;
  });

  it('requires authentication', async () => {
    await request(server()).get('/design').expect(401);
    await request(server()).post(`/design/${slug}/submit`).send({ answerJson: {} }).expect(401);
  });

  it('lists the module (not yet attempted) and returns its briefing', async () => {
    const list = await request(server()).get('/design').set(auth()).expect(200);
    const row = (list.body as any[]).find((m) => m.slug === slug);
    expect(row).toBeDefined();
    expect(row.type).toBe('HLD');
    expect(row.attempts).toBe(0);
    expect(row.bestScore).toBeNull();

    const detail = await request(server()).get(`/design/${slug}`).set(auth()).expect(200);
    expect(detail.body.contentMarkdown).toContain('Briefing');
    expect(detail.body.latestSubmission).toBeNull();
  });

  it('records a submission and reflects it in list + detail', async () => {
    const sub = await request(server())
      .post(`/design/${slug}/submit`)
      .set(auth())
      .send({ answerJson: answer(false), rubricScore: 71 })
      .expect(201);
    expect(sub.body.id).toBeDefined();
    expect(sub.body.rubricScore).toBe(71);

    const detail = await request(server()).get(`/design/${slug}`).set(auth()).expect(200);
    expect(detail.body.latestSubmission).not.toBeNull();
    expect(detail.body.latestSubmission.rubricScore).toBe(71);
    // answerJson round-trips (including the nested rubric map).
    expect(detail.body.latestSubmission.answerJson.requirements).toContain('shorten');
    expect(detail.body.latestSubmission.answerJson.rubric.c0).toBe(true);

    const list = await request(server()).get('/design').set(auth()).expect(200);
    const row = (list.body as any[]).find((m) => m.slug === slug);
    expect(row.attempts).toBe(1);
    expect(row.bestScore).toBe(71);
  });

  it('is append-only: a second submit bumps attempts, keeps the best, surfaces the latest', async () => {
    await sleep(10); // guarantee a distinct TIMESTAMP(3) so "latest" is deterministic
    await request(server())
      .post(`/design/${slug}/submit`)
      .set(auth())
      .send({ answerJson: answer(true), rubricScore: 86 })
      .expect(201);

    const list = await request(server()).get('/design').set(auth()).expect(200);
    const row = (list.body as any[]).find((m) => m.slug === slug);
    expect(row.attempts).toBe(2);
    expect(row.bestScore).toBe(86); // max of {71, 86}

    const detail = await request(server()).get(`/design/${slug}`).set(auth()).expect(200);
    expect(detail.body.latestSubmission.rubricScore).toBe(86); // newest attempt
  });

  it('validates the submit body', async () => {
    // answerJson missing -> 400
    await request(server())
      .post(`/design/${slug}/submit`)
      .set(auth())
      .send({ rubricScore: 50 })
      .expect(400);
    // rubricScore out of range -> 400
    await request(server())
      .post(`/design/${slug}/submit`)
      .set(auth())
      .send({ answerJson: {}, rubricScore: 150 })
      .expect(400);
    // unknown top-level field -> 400 (forbidNonWhitelisted)
    await request(server())
      .post(`/design/${slug}/submit`)
      .set(auth())
      .send({ answerJson: {}, bogus: true })
      .expect(400);
  });

  it('returns 404 for an unknown module', async () => {
    await request(server()).get('/design/does-not-exist').set(auth()).expect(404);
    await request(server())
      .post('/design/does-not-exist/submit')
      .set(auth())
      .send({ answerJson: {} })
      .expect(404);
  });
});
