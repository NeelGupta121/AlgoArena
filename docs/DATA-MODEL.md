# Data Model

PostgreSQL, accessed via Prisma. This doc is the human‑readable mirror of
`backend/prisma/schema.prisma`. Entities are grouped by the phase that introduces them,
but the full schema is defined up front so we never do a painful migration later.

## ER diagram

```mermaid
erDiagram
    User ||--o{ RefreshToken : has
    User ||--o{ Submission : makes
    User ||--o{ UserProblemProgress : tracks
    User ||--o{ LessonProgress : tracks
    User ||--o{ ReviewCard : owns
    User ||--o| Rating : has
    User ||--o{ ContestParticipation : joins

    Topic ||--o{ Lesson : contains
    Topic ||--o{ Problem : groups

    Problem ||--o{ TestCase : has
    Problem ||--o{ CodeTemplate : has
    Problem ||--o{ Submission : receives
    Problem ||--o{ UserProblemProgress : appears_in
    Problem ||--o{ ReviewCard : scheduled_as
    Problem }o--o{ Tag : tagged_with

    Lesson ||--o{ LessonProgress : appears_in

    Contest ||--o{ ContestProblem : includes
    Contest ||--o{ ContestParticipation : has
    Problem ||--o{ ContestProblem : used_in

    DesignModule ||--o{ DesignSubmission : receives
    User ||--o{ DesignSubmission : makes
```

## Core entities (Phase 1 — MVP)

### User
Identity + profile. Google is the launch provider; `googleId` is unique and nullable so
other providers can be added later without migration.

| Field | Type | Notes |
|---|---|---|
| id | uuid (PK) | |
| email | string, unique | from Google |
| googleId | string, unique, nullable | Google `sub` claim |
| handle | string, unique | user‑chosen display handle |
| name | string | |
| avatarUrl | string, nullable | |
| role | enum(USER, ADMIN) | default USER |
| streakCount | int | current daily solve streak |
| lastActiveOn | date, nullable | streak bookkeeping |
| createdAt / updatedAt | timestamp | |

### RefreshToken
Rotating refresh tokens for JWT sessions. We store a **hash**, never the raw token.

| id | userId (FK) | tokenHash | expiresAt | revokedAt (nullable) | createdAt |

### Topic
A DSA track (Arrays, Graphs, DP…). `order` drives curriculum sequence.

| id | slug (unique) | name | description | order |

### Lesson
Markdown teaching content within a topic.

| id | topicId (FK) | slug | title | contentMarkdown | order | estMinutes |

### Problem
A practice problem in **our own** bank (see `JUDGE-DECISION.md`).

| Field | Type | Notes |
|---|---|---|
| id | uuid | |
| slug | string, unique | |
| title | string | |
| difficulty | enum(EASY, MEDIUM, HARD) | drives rating weight |
| topicId | FK, nullable | primary topic |
| statementMarkdown | text | problem statement |
| constraints | text | |
| timeLimitMs | int | judge limit |
| memoryLimitKb | int | judge limit |
| leetcodeUrl | string, nullable | optional deep‑link to equivalent LC problem |
| isPublished | bool | draft vs live |

### Tag  /  ProblemTag (implicit M:N)
Free‑form tags ("two‑pointers", "binary‑search"). Prisma implicit many‑to‑many.

### TestCase
| id | problemId (FK) | input (text) | expectedOutput (text) | isSample (bool) | ordinal |

Sample cases are shown to the user; hidden cases judge correctness.

### CodeTemplate
Per‑language starter code / function signature.

| id | problemId (FK) | language (enum) | template (text) |

### Submission
One judged attempt.

| Field | Type | Notes |
|---|---|---|
| id | uuid | |
| userId | FK | |
| problemId | FK | |
| language | enum | |
| sourceCode | text | |
| status | enum(PENDING, RUNNING, ACCEPTED, WRONG_ANSWER, TLE, MLE, RUNTIME_ERROR, COMPILE_ERROR) | |
| runtimeMs | int, nullable | |
| memoryKb | int, nullable | |
| passedCount / totalCount | int | test results |
| judge0Token | string, nullable | correlation to Judge0 |
| createdAt | timestamp | |

### UserProblemProgress
Fast lookup of a user's status per problem (denormalized from submissions for speed).

| userId (FK) | problemId (FK) | status enum(TODO, ATTEMPTED, SOLVED) | solvedAt | @@id([userId, problemId]) |

### LessonProgress
| userId (FK) | lessonId (FK) | completedAt | @@id([userId, lessonId]) |

### ReviewCard  (spaced repetition — our differentiator)
SM‑2‑style scheduling so users review problems right before forgetting.

| id | userId (FK) | problemId (FK) | easeFactor (float) | intervalDays (int) | reps (int) | dueAt (timestamp) |

## Phase 2 entities (Compete) — defined now, surfaced later
- **Rating** — `userId (unique FK)`, `rating`, `deviation`, `volatility` (Glicko‑2), `updatedAt`.
- **RatingChange** — history: `userId`, `contestId?`, `oldRating`, `newRating`, `delta`, `createdAt`.
- **Contest** — `slug`, `title`, `startsAt`, `endsAt`, `status enum(DRAFT, SCHEDULED, LIVE, FINISHED)`.
- **ContestProblem** — `contestId`, `problemId`, `points`, `ordinal`.
- **ContestParticipation** — `contestId`, `userId`, `score`, `rank`, `finishedAt`.

## Phase 3 entities (Design)
- **DesignModule** — `slug`, `title`, `type enum(HLD, LLD, SYSTEM_DESIGN)`, `contentMarkdown`, `order`.
- **DesignSubmission** — `userId`, `moduleId`, `answerJson` (canvas/state), `rubricScore?`, `createdAt`.

## Indexing notes
- `Submission (userId, problemId, createdAt)` for a user's history per problem.
- `ReviewCard (userId, dueAt)` for the daily review queue.
- `Problem (topicId, difficulty)` for browsing.
- Uniques: `User.email`, `User.googleId`, `User.handle`, `Problem.slug`, `Topic.slug`.
