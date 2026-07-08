# ADR‑001: How we handle "LeetCode problems" and code judging

- **Status:** Accepted
- **Deciders:** Founder/eng
- **Context date:** project inception

## Context

The product vision says "solve DSA problems from LeetCode." Taken literally that is
**not viable**, for two independent reasons:

1. **Legal / ToS.** LeetCode problem statements, test cases, editorials, and their judge
   are proprietary. LeetCode exposes **no official public API** for retrieving problems or
   submitting solutions. Scraping their content or reverse‑engineering their private GraphQL
   endpoints to embed problems/judging in our app violates their Terms of Service and
   creates real legal and takedown risk. We will **not** do this.

2. **Execution.** Judging code requires running untrusted code against test cases in a
   sandbox. That is a backend capability regardless of where problems come from. A phone
   cannot (and should not) execute untrusted submissions.

So there are actually **two** decisions: (A) where problem content comes from, and
(B) how we execute/judge code.

## Decision A — Problem content: build our own bank, deep‑link to LeetCode

We maintain **our own curated problem bank**, authored or sourced from
license‑compatible material, covering the same *patterns* LeetCode is known for
(two‑pointers, sliding window, BFS/DFS, DP, etc.). Each problem may optionally carry a
`leetcodeUrl` so users can jump to the equivalent LeetCode problem and track it in AlgoArena.

**Alternatives considered**
| Option | Verdict |
|---|---|
| Scrape / embed LeetCode problems + private API | ❌ ToS violation, legal + takedown risk, brittle. Rejected. |
| Deep‑link only (no in‑app solving, just tracking) | ⚠️ Cheap + fully legal, but weak product — no judge, no rating. Kept as a *complement*, not the core. |
| **Own curated bank + optional deep‑links** | ✅ **Chosen.** Full control of statements/tests/rating; legally clean; deep‑links preserve the "LeetCode" utility. |
| License a commercial problem set | 💰 Possible later; unnecessary cost at MVP. |

**Consequence:** content authoring is now the dominant cost of the product (reflected in
`MVP-SCOPE.md`). We accept this; it is also our moat (guided ordering + quality > volume).

## Decision B — Code execution: self‑hosted Judge0

We run **Judge0** (open‑source, AGPL/CE), self‑hosted via Docker, as the execution engine.
Flow: app sends source → our API creates a Judge0 submission per test case (or batch) →
polls/receives callback → we map Judge0 status codes to our `SubmissionStatus` and persist.

**Alternatives considered**
| Option | Pros | Cons | Verdict |
|---|---|---|---|
| **Judge0 self‑hosted** | Own it, no per‑call fee, multi‑language, well‑known status codes, batch API | We operate the sandbox (isolate/cgroups), scaling is on us | ✅ **Chosen** |
| Judge0 via RapidAPI (managed) | Zero ops to start | Per‑request cost, rate limits, data leaves our control | Good for a **spike/day‑1 demo**; migrate to self‑host before scale |
| Piston (engineered‑arts) | Lightweight, easy | Fewer guardrails around limits/quotas than Judge0 | Fallback option |
| Build our own container runner | Max control | Large security surface, months of work | ❌ Not now |

## Security & cost guardrails (mandatory, not optional)
Untrusted code execution is the highest‑risk surface in the system:
- Run Judge0 workers **isolated** (its `isolate` sandbox; no outbound network from the sandbox).
- Enforce `timeLimitMs` / `memoryLimitKb` per problem; hard caps on output size and processes.
- **Rate‑limit** submissions per user; queue + bounded worker pool to cap cost/blast radius.
- Never run the judge in the same trust boundary as the app DB; separate network/segment.
- Store only what we need from execution; treat all submission output as untrusted.

## Language set at launch
Python, Java, C++, JavaScript, Go (Judge0 language IDs configured in the submissions service).

## Status codes mapping (Judge0 → AlgoArena)
| Judge0 | AlgoArena `SubmissionStatus` |
|---|---|
| In Queue / Processing | PENDING / RUNNING |
| Accepted | ACCEPTED |
| Wrong Answer | WRONG_ANSWER |
| Time Limit Exceeded | TLE |
| (Memory limit) | MLE |
| Runtime Error (various) | RUNTIME_ERROR |
| Compilation Error | COMPILE_ERROR |

## Summary
> We do **not** use LeetCode's problems or judge. We build our **own** problem bank
> (optionally deep‑linking to LeetCode) and execute/judge code on a **self‑hosted Judge0**,
> behind strict sandboxing and rate limits.
