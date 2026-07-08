# Authoring AlgoArena content

This guide explains how to add and edit the three kinds of curriculum content —
**lessons** (Learn), **problems** (Practice), and **design modules** (Design) — plus
the **topics** that group them.

There are two ways to author, aimed at two audiences:

| Path | Who | When |
|---|---|---|
| **Admin UI** (in-app) | Non-developers / content authors | Day-to-day: add or fix one item at a time. Changes go live immediately — no redeploy or re-seed. |
| **Seed file** (`backend/prisma/seed.ts`) | Developers | Bulk authoring, version-controlled base curriculum, fresh-environment bootstrap. |

Both write to the **same** Postgres tables and are served by the same read-only public
APIs (`/lessons`, `/problems`, `/design`). Everything is keyed by a unique **`slug`**.

---

## The content model

```
Topic ──┬── Lesson              (Learn: markdown lessons)
        └── Problem ──┬── TestCase       (sample = shown on Run; hidden = used on Submit)
                      ├── CodeTemplate   (per-language starter code, optional)
                      └── Tag            (many-to-many, optional)

DesignModule                    (Design: HLD / LLD / System-design briefings, self-assessed)
```

- A **Topic** is a curriculum section (e.g. *Arrays*, *Graphs*). Lessons and problems
  belong to a topic (a problem's topic is optional).
- A **Lesson** is a markdown article with an estimated read time.
- A **Problem** has a markdown statement, optional constraints, limits, a **published**
  flag, at least one **test case**, and optional per-language **templates** and **tags**.
  Judging is **stdin → stdout** (Codeforces-style): the submitted program reads STDIN and
  prints to STDOUT, and Judge0 compares stdout against each test case's `expectedOutput`.
- A **Design module** is a markdown briefing with a `type` (`HLD`, `LLD`, or
  `SYSTEM_DESIGN`). It's interactive but **self-assessed** — the learner writes an answer
  per section and self-scores against the "what strong answers cover" rubric.

### Field conventions

- **`slug`** — kebab-case (`^[a-z0-9]+(?:-[a-z0-9]+)*$`), globally unique per entity type.
  It's the stable public identifier (`/lesson/two-pointers`), so avoid renaming a live slug.
- **`order`** — integer sort key (ascending) within a list.
- **Markdown** — lessons, problem statements, and design briefings are rendered with
  `flutter_markdown` (headings, lists, code fences, tables, links).
- **`isPublished`** (problems) — drafts (`false`) are hidden from Practice; flip to `true`
  to release. Lessons and design modules are always visible once created.
- **Enums** — `Difficulty`: `EASY | MEDIUM | HARD`. `Language`:
  `PYTHON | JAVA | CPP | JAVASCRIPT | GO`. `DesignType`: `HLD | LLD | SYSTEM_DESIGN`.

---

## Path A — Admin UI (recommended for non-developers)

### 1. Get the ADMIN role

Content authoring is gated to users with `role = ADMIN`.

- **Local / dev**: the seed ships **`alice@algoarena.dev`** as an ADMIN. Log in with the
  dev-only endpoint (blocked in production):
  ```bash
  curl -X POST http://localhost:3000/auth/dev-login \
       -H 'content-type: application/json' -d '{"email":"alice@algoarena.dev"}'
  ```
- **Production**: an existing admin (or a DBA) grants the role directly:
  ```sql
  UPDATE "User" SET role = 'ADMIN' WHERE email = 'author@yourteam.com';
  ```
  The change takes effect on the user's next login (the role is embedded in the JWT).
- **In-app (once one admin exists)**: an ADMIN opens **Content admin → Users** and taps
  **Make admin** / **Make user**. You can't change your own role, and the last remaining
  admin can't be demoted (self-lockout protection).

![Admin Users — promote / demote](img/admin-users.png)

### 2. Open the authoring hub

Sign in, go to the **Profile** tab, and tap **Content admin** (this entry only appears
for admins). You'll see a card per content type with live counts.

![Content admin dashboard](img/admin-dashboard.png)

### 3. Add or edit content

Each manager works the same way: a list with a **＋ New …** button; tap any row to edit;
the trash icon to delete (with a confirmation).

- **Topics** — a small dialog: slug, name, description, order. A topic can't be deleted
  while it still has lessons or problems (reassign or remove those first).
- **Lessons** — pick a **Topic**, set slug/title/est-minutes/order, write the **Markdown**
  body, Save.
- **Problems** — set slug, title, difficulty, optional topic, and the **Published** switch;
  write the statement (+ optional constraints); add **test cases** (mark the visible ones
  **Sample**; the rest are hidden and only used on Submit); optionally add per-language
  **starter templates** and comma-separated **tags**. At least one test case is required.
- **Design modules** — pick a **Type** (HLD/LLD/System design), set slug/title/order, write
  the briefing **Markdown**, Save.

Saved changes are live immediately for all learners.

**Screenshots**

*Topic editor (dialog):*

![Topic editor dialog](img/admin-topic-dialog.png)

*Lesson editor:*

![Lesson editor](img/admin-lesson-editor.png)

*Problem editor (fields + dynamic test cases):*

![Problem editor](img/admin-problem-editor.png)

*Design-module editor:*

![Design module editor](img/admin-design-editor.png)

---

## Path B — Seed file (developers, bulk)

`backend/prisma/seed.ts` is the version-controlled base curriculum. It's **idempotent**:
topics, lessons, problems, and design modules are `upsert`ed **by slug**, so re-running
updates existing content in place (a problem's test cases and templates are
delete-and-recreated).

### Add content

Append an entry to the relevant array in `seed.ts`:

```ts
// Topic
const topics = [
  // …
  { slug: 'heaps', name: 'Heaps', description: 'Priority queues & the heap invariant.', order: 9 },
];

// Lesson (references its topic by slug)
const lessons = [
  // …
  {
    topicSlug: 'heaps', slug: 'heaps-intro', title: 'Heaps 101', order: 1, estMinutes: 8,
    content: `# Heaps\n\nA **heap** is a complete binary tree that maintains the heap property…`,
  },
];

// Design module
const designModules = [
  // …
  { slug: 'hld-rate-limiter', type: DesignType.HLD, order: 4, title: 'Design a Rate Limiter',
    contentMarkdown: `# Design a Rate Limiter (HLD)\n\n…` },
];
```

Problems are authored with nested `testCases` + `codeTemplates` + `tags` — copy the shape
of an existing entry (e.g. `two-sum`).

> **Template-literal gotcha:** seed markdown lives in `` `backticks` ``. Escape any literal
> backtick as `` \` `` and any `${` you don't intend as interpolation, or the seed won't parse.

### Apply

```bash
cd backend
npx prisma db seed        # or: npm run prisma:seed
```

Schema changes are separate (`npx prisma migrate dev` / `migrate deploy`); the seed only
manages **content**, not structure.

---

## Admin API reference

All routes are under `/admin`, require a Bearer JWT, and are **ADMIN-only** — a non-admin
token gets `403`, an anonymous request `401` (`JwtAuthGuard` + `RolesGuard` +
`@Roles(Role.ADMIN)`). Bodies are validated (`class-validator`); unknown fields are
rejected (`forbidNonWhitelisted`). Slug/unique clashes return `409`; a bad `topicSlug`
returns `400`.

| Method & path | Purpose |
|---|---|
| `GET /admin/topics` · `POST /admin/topics` · `PATCH /admin/topics/:id` · `DELETE /admin/topics/:id` | Topics (delete blocked while non-empty) |
| `GET /admin/lessons` · `GET /admin/lessons/:id` · `POST /admin/lessons` · `PATCH /admin/lessons/:id` · `DELETE /admin/lessons/:id` | Lessons |
| `GET /admin/design` · `GET /admin/design/:id` · `POST /admin/design` · `PATCH /admin/design/:id` · `DELETE /admin/design/:id` | Design modules |
| `GET /admin/problems` · `GET /admin/problems/:id` · `POST /admin/problems` · `PATCH /admin/problems/:id` · `DELETE /admin/problems/:id` | Problems (list includes **drafts**; get includes **hidden** test cases) |
| `GET /admin/users` · `PATCH /admin/users/:id/role` | Users — list all users + promote/demote (`role`: `USER`/`ADMIN`). Can't change your own role; the last admin is protected |

**Semantics**

- `PATCH` is a partial update — omitted fields are left unchanged.
- On a problem `PATCH`, providing `tags`, `testCases`, or `codeTemplates` **replaces** that
  child set wholesale; omitting it leaves the existing children untouched. Pass
  `topicSlug: ""` to clear a problem's topic.

**Create a problem (example)**

```bash
curl -X POST http://localhost:3000/admin/problems \
  -H "authorization: Bearer $ADMIN_JWT" -H 'content-type: application/json' -d '{
    "slug": "reverse-string", "title": "Reverse a String", "difficulty": "EASY",
    "topicSlug": "strings", "isPublished": true,
    "statementMarkdown": "Read a line and print it reversed.",
    "tags": ["strings", "two-pointers"],
    "testCases": [
      { "input": "hello\n", "expectedOutput": "olleh", "isSample": true },
      { "input": "abc\n",   "expectedOutput": "cba",   "isSample": false }
    ],
    "codeTemplates": [
      { "language": "PYTHON", "template": "import sys\nprint(sys.stdin.readline().strip()[::-1])" }
    ]
  }'
```

---

## Cautions

- **Deletes cascade.** Deleting a **problem** also removes its test cases, templates, and
  all learner submissions/progress on it; deleting a **lesson** or **design module** removes
  learner progress/submissions on it. The UI confirms first. Prefer un-publishing a problem
  (`isPublished: false`) over deleting one that has history.
- **Topic deletion is guarded** — the server refuses to delete a topic that still owns
  lessons or problems, to prevent an accidental cascade wipe.
- **Slugs are public identifiers.** Renaming a live slug changes its URL and breaks existing
  links/bookmarks; prefer editing the title/body and keeping the slug stable.
