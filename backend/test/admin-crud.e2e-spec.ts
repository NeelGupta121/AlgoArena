import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { SchedulerRegistry } from '@nestjs/schedule';
import request from 'supertest';
import { Role } from '@prisma/client';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/prisma/prisma.service';

/**
 * End-to-end: admin content authoring CRUD + authorization.
 *
 * Drives the REAL HTTP stack (JwtAuthGuard + RolesGuard + the AdminModule)
 * against a live Postgres. Proves:
 *   - the /admin surface is ADMIN-only (anon -> 401, non-admin USER -> 403),
 *   - an ADMIN can create/read/update/delete topics, lessons, design modules,
 *     and problems (incl. nested test cases / templates / tags),
 *   - validation + conflict edges (bad topicSlug -> 400, empty testCases -> 400,
 *     duplicate slug -> 409, non-empty topic delete -> 400).
 *
 * Requirements: DATABASE_URL reachable (`docker compose up -d` + `prisma migrate
 * deploy` / `db push`). No seed, no Judge0. Fixtures are uniquely namespaced and
 * deleted in afterAll.  Run: `npm run test:e2e`
 */
describe('Admin CRUD (e2e): authoring + role gating', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  const ns = `e2e-admin-${Date.now()}`;
  const adminEmail = `${ns}-admin@algoarena.test`;
  const userEmail = `${ns}-user@algoarena.test`;

  // Namespaced content slugs so the suite is collision-free and re-runnable.
  const topicSlug = `${ns}-arrays`;
  const lessonSlug = `${ns}-two-pointers`;
  const designSlug = `${ns}-hld-cache`;
  const problemSlug = `${ns}-sum-two`;
  const tagName = `${ns}-tag`;

  let adminId: string;
  let userId: string;
  let adminToken: string;
  let userToken: string;

  let topicId: string;
  let lessonId: string;
  let designId: string;
  let problemId: string;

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
    await seedUsers();
  });

  afterAll(async () => {
    await cleanup();
    await app?.close();
  });

  /** One ADMIN and one USER — dev-login mints tokens for them (no content seeded). */
  async function seedUsers(): Promise<void> {
    const admin = await prisma.user.create({
      data: {
        email: adminEmail,
        handle: `${ns}-admin`,
        name: 'E2E Admin',
        googleId: `${ns}-admin`,
        role: Role.ADMIN,
      },
    });
    const user = await prisma.user.create({
      data: {
        email: userEmail,
        handle: `${ns}-user`,
        name: 'E2E User',
        googleId: `${ns}-user`,
        role: Role.USER,
      },
    });
    adminId = admin.id;
    userId = user.id;
  }

  /** Delete any content this suite created (namespaced), then the users. */
  async function cleanup(): Promise<void> {
    if (!prisma) return;
    await prisma.problem.deleteMany({ where: { slug: { startsWith: ns } } });
    await prisma.lesson.deleteMany({ where: { slug: { startsWith: ns } } });
    await prisma.designModule.deleteMany({ where: { slug: { startsWith: ns } } });
    await prisma.topic.deleteMany({ where: { slug: { startsWith: ns } } });
    await prisma.tag.deleteMany({ where: { name: { startsWith: ns } } });
    const users = [adminId, userId].filter(Boolean);
    await prisma.refreshToken.deleteMany({ where: { userId: { in: users } } });
    if (users.length) await prisma.user.deleteMany({ where: { id: { in: users } } });
  }

  const server = () => app.getHttpServer();
  const asAdmin = () => ({ Authorization: `Bearer ${adminToken}` });
  const asUser = () => ({ Authorization: `Bearer ${userToken}` });

  // -------------------------------------------------------------- auth setup

  it('dev-login mints tokens for the ADMIN and the USER', async () => {
    const a = await request(server()).post('/auth/dev-login').send({ email: adminEmail }).expect(201);
    expect(a.body.user.role).toBe('ADMIN');
    adminToken = a.body.accessToken;

    const u = await request(server()).post('/auth/dev-login').send({ email: userEmail }).expect(201);
    expect(u.body.user.role).toBe('USER');
    userToken = u.body.accessToken;
  });

  it('the /admin surface requires authentication (401) and the ADMIN role (403)', async () => {
    // Anonymous -> 401 (JwtAuthGuard).
    await request(server()).get('/admin/topics').expect(401);
    await request(server()).post('/admin/topics').send({ slug: `${ns}-x`, name: 'X' }).expect(401);
    // Authenticated non-admin -> 403 (RolesGuard).
    await request(server()).get('/admin/topics').set(asUser()).expect(403);
    await request(server())
      .post('/admin/topics')
      .set(asUser())
      .send({ slug: `${ns}-x`, name: 'X' })
      .expect(403);
  });

  // ------------------------------------------------------------------ topics

  it('ADMIN creates, lists, and updates a topic', async () => {
    const created = await request(server())
      .post('/admin/topics')
      .set(asAdmin())
      .send({ slug: topicSlug, name: 'E2E Arrays', description: 'Contiguous memory.', order: 1 })
      .expect(201);
    expect(created.body.slug).toBe(topicSlug);
    topicId = created.body.id;

    const list = await request(server()).get('/admin/topics').set(asAdmin()).expect(200);
    const row = (list.body as any[]).find((t) => t.slug === topicSlug);
    expect(row).toBeDefined();
    expect(row._count.lessons).toBe(0);
    expect(row._count.problems).toBe(0);

    await request(server())
      .patch(`/admin/topics/${topicId}`)
      .set(asAdmin())
      .send({ name: 'E2E Arrays (renamed)' })
      .expect(200);

    const after = await request(server()).get('/admin/topics').set(asAdmin()).expect(200);
    expect((after.body as any[]).find((t) => t.slug === topicSlug).name).toBe('E2E Arrays (renamed)');
  });

  it('rejects a duplicate topic slug (409) and a bad slug format (400)', async () => {
    await request(server())
      .post('/admin/topics')
      .set(asAdmin())
      .send({ slug: topicSlug, name: 'Dup' })
      .expect(409);
    await request(server())
      .post('/admin/topics')
      .set(asAdmin())
      .send({ slug: 'Not A Slug', name: 'Bad' })
      .expect(400);
  });

  // ----------------------------------------------------------------- lessons

  it('ADMIN creates a lesson under the topic and can read it back', async () => {
    const created = await request(server())
      .post('/admin/lessons')
      .set(asAdmin())
      .send({
        topicSlug,
        slug: lessonSlug,
        title: 'Two Pointers',
        contentMarkdown: '# Two Pointers\n\nWalk two indices.',
        estMinutes: 9,
        order: 1,
      })
      .expect(201);
    lessonId = created.body.id;

    const detail = await request(server()).get(`/admin/lessons/${lessonId}`).set(asAdmin()).expect(200);
    expect(detail.body.contentMarkdown).toContain('Two Pointers');
    expect(detail.body.topic.slug).toBe(topicSlug);

    const list = await request(server()).get('/admin/lessons').set(asAdmin()).expect(200);
    expect((list.body as any[]).some((l) => l.slug === lessonSlug)).toBe(true);
  });

  it('rejects a lesson with an unknown topicSlug (400)', async () => {
    await request(server())
      .post('/admin/lessons')
      .set(asAdmin())
      .send({
        topicSlug: `${ns}-nope`,
        slug: `${ns}-orphan`,
        title: 'Orphan',
        contentMarkdown: 'x',
      })
      .expect(400);
  });

  // ----------------------------------------------------------- design modules

  it('ADMIN creates a design module and can read it back', async () => {
    const created = await request(server())
      .post('/admin/design')
      .set(asAdmin())
      .send({
        slug: designSlug,
        title: 'Design a Cache',
        type: 'HLD',
        contentMarkdown: '# Design a Cache\n\nBriefing.',
        order: 1,
      })
      .expect(201);
    designId = created.body.id;

    const detail = await request(server()).get(`/admin/design/${designId}`).set(asAdmin()).expect(200);
    expect(detail.body.type).toBe('HLD');
    expect(detail.body.contentMarkdown).toContain('Briefing');
  });

  // ---------------------------------------------------------------- problems

  it('ADMIN creates a problem with nested test cases / template / tags', async () => {
    const created = await request(server())
      .post('/admin/problems')
      .set(asAdmin())
      .send({
        slug: problemSlug,
        title: 'Sum of Two',
        difficulty: 'EASY',
        topicSlug,
        statementMarkdown: '# Sum\n\nRead two ints, print their sum.',
        isPublished: false,
        tags: [tagName],
        testCases: [
          { input: '2 3\n', expectedOutput: '5', isSample: true },
          { input: '10 20\n', expectedOutput: '30', isSample: false },
        ],
        codeTemplates: [{ language: 'PYTHON', template: 'a,b=map(int,input().split());print(a+b)' }],
      })
      .expect(201);
    problemId = created.body.id;

    // Admin list includes the DRAFT with its test-case count.
    const list = await request(server()).get('/admin/problems').set(asAdmin()).expect(200);
    const row = (list.body as any[]).find((p) => p.slug === problemSlug);
    expect(row).toBeDefined();
    expect(row.isPublished).toBe(false);
    expect(row._count.testCases).toBe(2);

    // Get includes HIDDEN test cases + templates + tags.
    const detail = await request(server()).get(`/admin/problems/${problemId}`).set(asAdmin()).expect(200);
    expect(detail.body.testCases).toHaveLength(2);
    expect(detail.body.testCases.some((t: any) => t.isSample === false)).toBe(true);
    expect(detail.body.codeTemplates).toHaveLength(1);
    expect(detail.body.tags.map((t: any) => t.name)).toContain(tagName);
  });

  it('rejects a problem with no test cases (400)', async () => {
    await request(server())
      .post('/admin/problems')
      .set(asAdmin())
      .send({
        slug: `${ns}-notests`,
        title: 'No Tests',
        difficulty: 'EASY',
        statementMarkdown: 'x',
        testCases: [],
      })
      .expect(400);
  });

  it('ADMIN updates a problem: replaces test cases and publishes it', async () => {
    await request(server())
      .patch(`/admin/problems/${problemId}`)
      .set(asAdmin())
      .send({
        isPublished: true,
        testCases: [{ input: '1 1\n', expectedOutput: '2', isSample: true }],
      })
      .expect(200);

    const detail = await request(server()).get(`/admin/problems/${problemId}`).set(asAdmin()).expect(200);
    expect(detail.body.isPublished).toBe(true);
    expect(detail.body.testCases).toHaveLength(1); // replaced wholesale
    expect(detail.body.testCases[0].expectedOutput).toBe('2');
  });

  // --------------------------------------------------------- delete + gating

  it('refuses to delete a topic that still owns content (400)', async () => {
    await request(server()).delete(`/admin/topics/${topicId}`).set(asAdmin()).expect(400);
  });

  it('forbids a non-admin from deleting content (403)', async () => {
    await request(server()).delete(`/admin/problems/${problemId}`).set(asUser()).expect(403);
  });

  it('ADMIN deletes children then the now-empty topic', async () => {
    await request(server()).delete(`/admin/problems/${problemId}`).set(asAdmin()).expect(200);
    await request(server()).delete(`/admin/lessons/${lessonId}`).set(asAdmin()).expect(200);
    await request(server()).delete(`/admin/design/${designId}`).set(asAdmin()).expect(200);
    await request(server()).delete(`/admin/topics/${topicId}`).set(asAdmin()).expect(200);

    const list = await request(server()).get('/admin/topics').set(asAdmin()).expect(200);
    expect((list.body as any[]).some((t) => t.slug === topicSlug)).toBe(false);
  });

  it('returns 404 for unknown ids', async () => {
    await request(server()).get('/admin/problems/00000000-0000-0000-0000-000000000000').set(asAdmin()).expect(404);
    await request(server()).delete(`/admin/lessons/${lessonId}`).set(asAdmin()).expect(404); // already deleted
  });

  // --------------------------------------------------- Users (role management)

  it('the /admin/users surface is gated (anon 401, non-admin 403)', async () => {
    await request(server()).get('/admin/users').expect(401);
    await request(server()).get('/admin/users').set(asUser()).expect(403);
    await request(server())
      .patch(`/admin/users/${userId}/role`)
      .set(asUser())
      .send({ role: 'ADMIN' })
      .expect(403);
  });

  it('ADMIN lists users with role + identity, ADMINs first', async () => {
    const res = await request(server()).get('/admin/users').set(asAdmin()).expect(200);
    const rows = res.body as Array<{
      id: string;
      email: string;
      handle: string;
      name: string;
      role: string;
    }>;
    const admin = rows.find((u) => u.id === adminId)!;
    const user = rows.find((u) => u.id === userId)!;
    expect(admin).toBeDefined();
    expect(user).toBeDefined();
    expect(admin.role).toBe('ADMIN');
    expect(user.role).toBe('USER');
    expect(admin.email).toBe(adminEmail);
    // ADMINs are ordered ahead of USERs (orderBy role desc).
    expect(rows.findIndex((u) => u.id === adminId)).toBeLessThan(
      rows.findIndex((u) => u.id === userId),
    );
  });

  it('ADMIN promotes a USER to ADMIN, then demotes back', async () => {
    const up = await request(server())
      .patch(`/admin/users/${userId}/role`)
      .set(asAdmin())
      .send({ role: 'ADMIN' })
      .expect(200);
    expect(up.body.role).toBe('ADMIN');

    // Two admins now exist, so demoting the (non-last) promoted user is allowed.
    const down = await request(server())
      .patch(`/admin/users/${userId}/role`)
      .set(asAdmin())
      .send({ role: 'USER' })
      .expect(200);
    expect(down.body.role).toBe('USER');
  });

  it('refuses to change your own role (400)', async () => {
    await request(server())
      .patch(`/admin/users/${adminId}/role`)
      .set(asAdmin())
      .send({ role: 'USER' })
      .expect(400);
  });

  it('validates the role body + unknown user', async () => {
    // invalid enum value -> 400
    await request(server())
      .patch(`/admin/users/${userId}/role`)
      .set(asAdmin())
      .send({ role: 'SUPERUSER' })
      .expect(400);
    // unknown top-level field -> 400 (forbidNonWhitelisted)
    await request(server())
      .patch(`/admin/users/${userId}/role`)
      .set(asAdmin())
      .send({ role: 'ADMIN', bogus: true })
      .expect(400);
    // unknown user id -> 404
    await request(server())
      .patch('/admin/users/00000000-0000-0000-0000-000000000000/role')
      .set(asAdmin())
      .send({ role: 'ADMIN' })
      .expect(404);
  });

  // NOTE: the "last remaining admin cannot be demoted" guard (400) is defensive
  // and not reachable over HTTP — the self-role-change check (400) always pre-empts
  // it. The actor is necessarily an ADMIN, so demoting any *other* admin still leaves
  // ≥1 admin, and demoting *yourself* is blocked first. Covered at the unit level by
  // the guard's presence; the reachable API paths are exercised above.
});
