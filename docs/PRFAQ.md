# AlgoArena — PR/FAQ

*Working‑backwards document. Dated in the future, written as if we've already launched.*

---

## Press Release

**AlgoArena launches: the app that turns interview prep into a game you actually finish.**

*Today AlgoArena opened to the public — a mobile and web app that helps engineers
master Data Structures & Algorithms, practice real coding problems, and learn system
design, with an independent skill rating that means something.*

Most people who start "grinding LeetCode" quit within two weeks. Not because the
problems are too hard, but because the experience is a flat, lonely list with no sense
of progress, no guidance on *what* to do next, and no way to know if you're actually
getting better. AlgoArena fixes that.

AlgoArena gives every learner three things:

1. **A guided path, not a firehose.** Concept lessons flow into hand‑picked practice
   problems, ordered so each one builds on the last. A spaced‑repetition engine brings
   back the problems you're about to forget — right before you forget them.
2. **A rating that's yours.** Every solved problem and every weekly contest feeds a
   Glicko‑2 skill rating. It's independent of any single platform and shows, honestly,
   where you stand and how fast you're improving.
3. **Design, taught interactively.** Beyond DSA, AlgoArena teaches Low‑Level Design and
   High‑Level / System Design through interactive modules — drag‑and‑drop architecture
   canvases, guided trade‑off decisions, and worked case studies — instead of walls of
   text.

"I'd bounced off DSA prep three times," said an early user. "AlgoArena was the first
time it felt like a game with a next level instead of a to‑do list I dreaded. I hit a
1600 rating and actually knew what that meant."

AlgoArena is available now on iOS, Android, and the web.

---

## Frequently Asked Questions

### Customer FAQ

**Q: How is this different from LeetCode / NeetCode / AlgoExpert / Educative?**
LeetCode is a problem *warehouse* with weak guidance. Course sites (Educative, AlgoExpert)
give structure but no live judge and no competitive rating. AlgoArena combines all three:
a guided curriculum, an in‑app judge, an honest skill rating, **and** interactive design
learning — with a game‑like loop (streaks, paths, spaced repetition, contests) engineered
so people actually keep going.

**Q: Can I solve the exact LeetCode problems inside the app?**
We don't copy LeetCode's problems or judge (that's their proprietary content). AlgoArena
has its **own** curated problem bank that covers the same patterns, plus optional deep‑links
so you can jump to the equivalent LeetCode problem and track it here. See
`docs/JUDGE-DECISION.md`.

**Q: What languages can I code in?**
Launch: Python, Java, C++, JavaScript, Go (driven by our Judge0 language set). More to follow.

**Q: Is the rating fair? What stops cheating?**
Ratings come from verified in‑app submissions and timed contests using Glicko‑2. Contest
submissions run in a sealed judge, with plagiarism/duplication checks and rate limits.

**Q: Is it free?**
Core learning path and practice are free. A paid tier adds contests history depth, premium
design case studies, and unlimited spaced‑repetition scheduling. (Monetization is a Phase‑4
concern; MVP is free.)

### Stakeholder / Engineering FAQ

**Q: Why Flutter?**
One codebase for iOS, Android, **and** web. Web matters because serious coding practice
happens on a laptop; mobile matters for lessons, review, and contests on the go.

**Q: Why build our own judge instead of an API?**
Control, cost, and legality. Self‑hosted **Judge0** gives us multi‑language sandboxed
execution we own. Details and alternatives in `docs/JUDGE-DECISION.md`.

**Q: Why Google OAuth only at launch?**
Fastest path to trustworthy identity with zero password handling. The auth layer is
provider‑agnostic (`AuthProvider` concept) so GitHub/Apple can be added later without a
data migration.

**Q: What's explicitly NOT in the MVP?**
Contests, the full design curriculum, social/following, and monetization. We ship the
**Learn + Practice + Progress** loop first. See `docs/MVP-SCOPE.md`.

**Q: What are the biggest risks?**
1. **Content cost** — curating quality problems + lessons + design case studies is the
   dominant effort, not the code.
2. **Judge abuse / cost** — untrusted code execution must be sandboxed and rate‑limited.
3. **Retention** — the "fun" has to be real; the game loop is a first‑class feature, not polish.

**Q: What does success look like in 6 months?**
A learner can sign in, follow a DSA path from Arrays through Graphs/DP, solve real problems
against the judge, see verified progress and a rating, and come back because the app tells
them exactly what to do next.
