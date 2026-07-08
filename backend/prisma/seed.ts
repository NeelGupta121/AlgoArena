/**
 * Idempotent seed for AlgoArena.
 *
 * JUDGING MODEL: problems are stdin/stdout (Codeforces-style). The program reads
 * from STDIN and prints the answer to STDOUT; Judge0 compares stdout to
 * expectedOutput. This is far simpler and more controllable than replicating
 * LeetCode's per-language function harnesses (see docs/JUDGE-DECISION.md), and is
 * the right MVP choice. LeetCode-style signature harnesses can be added later.
 *
 * Run:  npx prisma db seed   (or)   npm run prisma:seed
 */
import { PrismaClient, Difficulty, Language, ContestStatus, SubmissionStatus, Role, DesignType } from '@prisma/client';

const prisma = new PrismaClient();

const topics = [
  { slug: 'arrays', name: 'Arrays', description: 'Contiguous memory, indexing, two-pointers, prefix sums.', order: 1 },
  { slug: 'strings', name: 'Strings', description: 'Character arrays, parsing, and manipulation.', order: 2 },
  { slug: 'hashing', name: 'Hashing', description: 'Hash maps and sets for O(1) lookup.', order: 3 },
  { slug: 'linked-list', name: 'Linked Lists', description: 'Nodes, pointers, and in-place pointer surgery.', order: 4 },
  { slug: 'stacks-queues', name: 'Stacks & Queues', description: 'LIFO / FIFO structures and monotonic tricks.', order: 5 },
  { slug: 'trees', name: 'Trees', description: 'Binary trees, BSTs, traversals, and recursion.', order: 6 },
  { slug: 'graphs', name: 'Graphs', description: 'BFS, DFS, shortest paths, and connectivity.', order: 7 },
  { slug: 'dynamic-programming', name: 'Dynamic Programming', description: 'Overlapping subproblems and optimal substructure.', order: 8 },
];

const lessons = [
  // ---- Arrays ----
  {
    topicSlug: 'arrays', slug: 'arrays-intro', title: 'Arrays 101', order: 1, estMinutes: 8,
    content: `# Arrays

An **array** stores elements in contiguous memory, giving O(1) random access by index and O(n) search.

## When to reach for an array
- You need indexed access.
- The size is known or grows mostly at the end.

## Core patterns
- **Two pointers** — move indices inward/outward to avoid nested loops.
- **Prefix sums** — precompute cumulative sums for O(1) range queries.
- **Sliding window** — maintain a moving sub-range for subarray problems.`,
  },
  {
    topicSlug: 'arrays', slug: 'arrays-two-pointers', title: 'Two Pointers', order: 2, estMinutes: 9,
    content: `# Two Pointers

The two-pointer technique replaces an O(n^2) nested loop with a single O(n) pass by moving two indices toward each other, or in the same direction.

## Opposite ends
Start one pointer at the left, one at the right. Great for:
- Reversing in place.
- Finding a pair that sums to a target in a **sorted** array.
- Container / max-area problems.

## Same direction (fast/slow)
Two pointers moving forward at different speeds handle:
- Removing duplicates in place.
- Partitioning (push all zeros to the end).

Each pointer moves at most n times, so the total work is linear.`,
  },
  {
    topicSlug: 'arrays', slug: 'arrays-prefix-sums', title: 'Prefix Sums', order: 3, estMinutes: 8,
    content: `# Prefix Sums

A **prefix sum** array stores the running total: prefix[i] = a[0] + a[1] + ... + a[i-1].

With it, the sum of any range [l, r) is prefix[r] - prefix[l] in O(1) — after an O(n) precompute.

## Use it when
- You answer many range-sum queries.
- You count subarrays with a target sum (combine with a hash map of seen prefix sums).

## Beyond sums
The same idea extends to prefix XOR, prefix products, and 2-D prefix sums for submatrix queries.`,
  },

  // ---- Strings ----
  {
    topicSlug: 'strings', slug: 'strings-intro', title: 'Strings 101', order: 1, estMinutes: 7,
    content: `# Strings

A string is an immutable sequence of characters in most languages. Building a result with naive concatenation is O(n^2) — use a mutable buffer/list and join once instead.

## Watch out for
- ASCII vs Unicode: a "character" may be more than one byte.
- Case sensitivity and whitespace.

## Common tools
- Frequency arrays of size 26 for lowercase letters.
- Two pointers for palindromes and reversals.`,
  },
  {
    topicSlug: 'strings', slug: 'strings-sliding-window', title: 'Sliding Window', order: 2, estMinutes: 10,
    content: `# Sliding Window

A **sliding window** maintains a contiguous range [left, right] and slides it across the input, expanding right and shrinking left to keep an invariant.

## Template
1. Expand **right**, adding the new element to your window state.
2. While the window is invalid, shrink from the **left**.
3. Record the best answer for each valid window.

## When to use
- Longest / shortest substring under a constraint.
- Fixed-size window aggregates (max sum of k elements).

Each index enters and leaves the window at most once — O(n).`,
  },

  // ---- Hashing ----
  {
    topicSlug: 'hashing', slug: 'hashing-intro', title: 'Hash Maps & Sets', order: 1, estMinutes: 7,
    content: `# Hash Maps & Sets

A **hash map** trades memory for speed: average O(1) insert, lookup, and delete.

Use a **set** to answer "have I seen this before?" and a **map** to answer "how many, or where, did I see it?".

## Watch out
- Worst case is O(n) with adversarial collisions.
- Iteration order is not guaranteed.`,
  },
  {
    topicSlug: 'hashing', slug: 'hashing-patterns', title: 'Frequency & Grouping', order: 2, estMinutes: 9,
    content: `# Frequency & Grouping

Two workhorse hashing patterns:

## Frequency counting
Map each value to its count in one pass. Powers anagram checks, majority element, and first-unique-character.

## Grouping by key
Map a derived **key** to a list of items that share it — group anagrams by their sorted letters, or points by slope.

Both turn an O(n^2) comparison into an O(n) map build.`,
  },

  // ---- Linked Lists ----
  {
    topicSlug: 'linked-list', slug: 'linked-list-intro', title: 'Linked Lists', order: 1, estMinutes: 8,
    content: `# Linked Lists

A **linked list** is a chain of nodes, each holding a value and a pointer to the next node. Insert/delete at a known position is O(1), but access by index is O(n).

## Trade-offs vs arrays
- No random access, weaker cache locality.
- No shifting on insert/delete.

## Survival tips
- Draw the pointers before you code.
- A **dummy head** node removes annoying front-of-list edge cases.`,
  },
  {
    topicSlug: 'linked-list', slug: 'linked-list-fast-slow', title: 'Fast & Slow Pointers', order: 2, estMinutes: 9,
    content: `# Fast & Slow Pointers

Running two pointers through a list at different speeds solves many problems in one pass and O(1) space.

## Cycle detection (Floyd)
Move slow by 1 and fast by 2. If they meet, there is a cycle; if fast hits null, there is not.

## Middle of the list
When fast reaches the end, slow sits at the middle.

## Nth from the end
Advance one pointer n steps first, then move both until it reaches the end.`,
  },

  // ---- Stacks & Queues ----
  {
    topicSlug: 'stacks-queues', slug: 'stacks-queues-intro', title: 'Stacks & Queues', order: 1, estMinutes: 7,
    content: `# Stacks & Queues

A **stack** is LIFO (last in, first out) — a stack of plates. A **queue** is FIFO (first in, first out) — a line at a counter. Both offer O(1) push and pop.

## Where they show up
- Stacks: matching brackets, undo, expression evaluation, DFS.
- Queues: BFS, scheduling, streaming windows.

A **deque** (double-ended queue) supports O(1) work at both ends and powers sliding-window maxima.`,
  },
  {
    topicSlug: 'stacks-queues', slug: 'monotonic-stack', title: 'Monotonic Stack', order: 2, estMinutes: 10,
    content: `# Monotonic Stack

A **monotonic stack** keeps its elements sorted (increasing or decreasing). Before pushing, you pop everything that violates the order — and that pop is often where the answer is computed.

## Classic use: next greater element
Iterate once, keeping a decreasing stack of indices. When the current value is larger, pop and record that the current element is the "next greater" for each popped index.

Despite the inner loop, each element is pushed and popped once — O(n).`,
  },

  // ---- Trees ----
  {
    topicSlug: 'trees', slug: 'trees-intro', title: 'Trees', order: 1, estMinutes: 8,
    content: `# Trees

A **tree** is a connected, acyclic graph: one root, and every node has one parent. A **binary tree** limits each node to at most two children.

## Vocabulary
- **Height**: longest root-to-leaf path.
- **Balanced**: subtree heights differ by at most one.

Most tree problems are naturally **recursive**: solve the children, then combine at the current node.`,
  },
  {
    topicSlug: 'trees', slug: 'tree-traversals', title: 'Traversals', order: 2, estMinutes: 9,
    content: `# Traversals

Visiting every node has a few standard orders.

## Depth-first (DFS)
- **Pre-order**: node, left, right (copy a tree).
- **In-order**: left, node, right (sorted order for a BST).
- **Post-order**: left, right, node (free/delete a tree).

## Breadth-first (BFS)
Level by level using a queue — great for shortest path in an unweighted tree and level-grouped output.`,
  },
  {
    topicSlug: 'trees', slug: 'bst', title: 'Binary Search Trees', order: 3, estMinutes: 9,
    content: `# Binary Search Trees

A **BST** enforces a rule at every node: all keys in the left subtree are smaller, all keys in the right are larger. Search, insert, and delete run in O(h), where h is the height.

## The catch
h is O(log n) only if the tree stays balanced. A sorted insertion order degrades it to a linked list, O(n). Self-balancing trees (AVL, red-black) guarantee O(log n).

An **in-order** traversal of a BST visits keys in sorted order — a handy correctness check.`,
  },

  // ---- Graphs ----
  {
    topicSlug: 'graphs', slug: 'graphs-intro', title: 'Graphs', order: 1, estMinutes: 8,
    content: `# Graphs

A **graph** is a set of vertices connected by edges. Edges may be **directed** or **undirected**, **weighted** or not.

## Representations
- **Adjacency list**: a map from each vertex to its neighbors. Best for sparse graphs.
- **Adjacency matrix**: an n-by-n grid. Simple, but O(n^2) space.

Trees and grids are special graphs — many grid problems are graph traversals in disguise.`,
  },
  {
    topicSlug: 'graphs', slug: 'graph-bfs-dfs', title: 'BFS & DFS', order: 2, estMinutes: 11,
    content: `# BFS & DFS

The two fundamental graph traversals. Both visit every reachable vertex once; the difference is order and data structure.

## BFS (queue)
Explores in rings of increasing distance. Gives the **shortest path in an unweighted graph**.

## DFS (stack / recursion)
Goes as deep as possible before backtracking. Great for connectivity, cycle detection, and topological sort.

Always track **visited** vertices to avoid infinite loops. For weighted shortest paths, use Dijkstra instead.`,
  },

  // ---- Dynamic Programming ----
  {
    topicSlug: 'dynamic-programming', slug: 'dp-intro', title: 'Dynamic Programming', order: 1, estMinutes: 10,
    content: `# Dynamic Programming

**DP** solves a problem by combining answers to overlapping subproblems, storing each result so it is computed only once.

## Two signals it applies
- **Optimal substructure**: the best answer builds from best answers to smaller pieces.
- **Overlapping subproblems**: the same subproblem recurs many times.

## Two styles
- **Top-down**: recursion + memoization (cache results).
- **Bottom-up**: fill a table from base cases upward.`,
  },
  {
    topicSlug: 'dynamic-programming', slug: 'dp-patterns', title: 'DP Patterns', order: 2, estMinutes: 12,
    content: `# DP Patterns

Most DP problems fit a handful of shapes:

- **1-D on a sequence**: climbing stairs, house robber, max subarray.
- **2-D on two sequences**: edit distance, longest common subsequence.
- **Knapsack**: choose items under a capacity constraint.
- **Interval DP**: solve ranges and combine sub-ranges (matrix chain, burst balloons).

## How to design one
1. Define the **state** (what the indices mean).
2. Write the **transition** (how a state builds from smaller ones).
3. Set the **base cases**, then decide the fill order.`,
  },
];

/** Per-language full-program stubs that read all of STDIN. `hint` documents the input format. */
function templates(hint: string) {
  return [
    {
      language: Language.PYTHON,
      template:
        `import sys\n\ndef main():\n    data = sys.stdin.read().split()\n    # ${hint}\n    # TODO: parse data and print the answer\n\nmain()\n`,
    },
    {
      language: Language.JAVASCRIPT,
      template:
        `// ${hint}\nconst data = require('fs').readFileSync(0, 'utf8').trim().split(/\\s+/);\n// TODO: parse data and console.log the answer\n`,
    },
    {
      language: Language.JAVA,
      template:
        `import java.util.*;\nimport java.io.*;\n\npublic class Main {\n    public static void main(String[] args) throws IOException {\n        BufferedReader br = new BufferedReader(new InputStreamReader(System.in));\n        // ${hint}\n        // TODO: read input and print the answer\n    }\n}\n`,
    },
    {
      language: Language.CPP,
      template:
        `#include <bits/stdc++.h>\nusing namespace std;\n\nint main() {\n    // ${hint}\n    // TODO: read input and print the answer\n    return 0;\n}\n`,
    },
    {
      language: Language.GO,
      template:
        `package main\n\nimport (\n\t"bufio"\n\t"fmt"\n\t"os"\n)\n\nfunc main() {\n\treader := bufio.NewReader(os.Stdin)\n\t_ = reader\n\t// ${hint}\n\t// TODO: read input and print the answer\n\tfmt.Print("")\n}\n`,
    },
  ];
}

interface ProblemSeed {
  slug: string; title: string; difficulty: Difficulty; topicSlug: string;
  statement: string; constraints: string; leetcodeUrl?: string; hint: string;
  tags: string[];
  samples: { input: string; output: string }[];
  hidden: { input: string; output: string }[];
}

const problems: ProblemSeed[] = [
  {
    slug: 'sum-of-array', title: 'Sum of Array', difficulty: Difficulty.EASY, topicSlug: 'arrays',
    tags: ['array', 'math'],
    hint: 'Line 1: n. Line 2: n integers. Print their sum.',
    statement: '# Sum of Array\n\nRead `n`, then `n` integers, and print their **sum**.\n\n## Input\n- Line 1: integer `n`\n- Line 2: `n` space-separated integers\n\n## Output\n- A single integer: the sum.',
    constraints: '`1 <= n <= 10^5`, each value fits in a 32-bit integer.',
    samples: [{ input: '3\n1 2 3', output: '6' }],
    hidden: [{ input: '5\n10 20 30 40 50', output: '150' }, { input: '1\n-5', output: '-5' }],
  },
  {
    slug: 'reverse-string', title: 'Reverse String', difficulty: Difficulty.EASY, topicSlug: 'strings',
    tags: ['string', 'two-pointers'], leetcodeUrl: 'https://leetcode.com/problems/reverse-string/',
    hint: 'Read one line (a word); print it reversed.',
    statement: '# Reverse String\n\nRead a single line containing a word and print it **reversed**.\n\n## Input\n- A single line with one token (no spaces).\n\n## Output\n- The reversed string.',
    constraints: '`1 <= length <= 10^4`, ASCII letters only.',
    samples: [{ input: 'hello', output: 'olleh' }],
    hidden: [{ input: 'abc', output: 'cba' }, { input: 'racecar', output: 'racecar' }],
  },
  {
    slug: 'count-distinct', title: 'Count Distinct Elements', difficulty: Difficulty.EASY, topicSlug: 'hashing',
    tags: ['hash-set', 'array'],
    hint: 'Line 1: n. Line 2: n integers. Print how many distinct values.',
    statement: '# Count Distinct Elements\n\nRead `n`, then `n` integers, and print the count of **distinct** values.\n\n## Input\n- Line 1: integer `n`\n- Line 2: `n` space-separated integers\n\n## Output\n- One integer: the number of distinct values.',
    constraints: '`1 <= n <= 10^5`.',
    samples: [{ input: '5\n1 2 2 3 3', output: '3' }],
    hidden: [{ input: '4\n7 7 7 7', output: '1' }, { input: '6\n1 2 3 4 5 6', output: '6' }],
  },
  {
    slug: 'max-subarray-sum', title: 'Maximum Subarray Sum', difficulty: Difficulty.MEDIUM, topicSlug: 'arrays',
    tags: ['array', 'dynamic-programming', 'kadane'], leetcodeUrl: 'https://leetcode.com/problems/maximum-subarray/',
    hint: 'Line 1: n. Line 2: n integers. Print the max contiguous subarray sum (Kadane).',
    statement: '# Maximum Subarray Sum\n\nRead `n`, then `n` integers, and print the largest sum of any **contiguous** non-empty subarray.\n\n## Input\n- Line 1: integer `n`\n- Line 2: `n` space-separated integers\n\n## Output\n- One integer: the maximum subarray sum.\n\n> Hint: Kadane\'s algorithm runs in O(n).',
    constraints: '`1 <= n <= 10^5`, values in `[-10^4, 10^4]`.',
    samples: [{ input: '9\n-2 1 -3 4 -1 2 1 -5 4', output: '6' }],
    hidden: [{ input: '1\n-3', output: '-3' }, { input: '5\n1 2 3 4 5', output: '15' }],
  },
  {
    slug: 'two-sum-indices', title: 'Two Sum (Indices)', difficulty: Difficulty.MEDIUM, topicSlug: 'hashing',
    tags: ['hash-map', 'array'], leetcodeUrl: 'https://leetcode.com/problems/two-sum/',
    hint: 'Line 1: n. Line 2: target. Line 3: n integers. Print the two 0-based indices (ascending) that sum to target. Answer is unique.',
    statement: '# Two Sum (Indices)\n\nGiven an array and a target, print the **two 0-based indices** whose values sum to the target. The answer is guaranteed unique; print the indices in ascending order separated by a space.\n\n## Input\n- Line 1: integer `n`\n- Line 2: integer `target`\n- Line 3: `n` space-separated integers\n\n## Output\n- Two indices `i j` (i < j).',
    constraints: '`2 <= n <= 10^5`. Exactly one valid answer exists.',
    samples: [{ input: '4\n9\n2 7 11 15', output: '0 1' }],
    hidden: [{ input: '3\n6\n3 2 4', output: '1 2' }, { input: '2\n6\n3 3', output: '0 1' }],
  },

  // ---- Linked Lists ----
  {
    slug: 'middle-of-linked-list', title: 'Middle of the Linked List', difficulty: Difficulty.EASY, topicSlug: 'linked-list',
    tags: ['linked-list', 'two-pointers'], leetcodeUrl: 'https://leetcode.com/problems/middle-of-the-linked-list/',
    hint: 'Line 1: n. Line 2: n values. Print the middle node value (0-based index n/2; for even n, the second middle).',
    statement: '# Middle of the Linked List\n\nGiven a list of `n` values, print the value of the **middle** node (0-based index `n/2`). For even `n`, print the second of the two middle nodes.\n\n## Input\n- Line 1: integer `n`\n- Line 2: `n` space-separated integers\n\n## Output\n- The middle value.',
    constraints: '`1 <= n <= 10^5`.',
    samples: [{ input: '5\n1 2 3 4 5', output: '3' }],
    hidden: [{ input: '4\n1 2 3 4', output: '3' }, { input: '1\n7', output: '7' }],
  },

  // ---- Stacks & Queues ----
  {
    slug: 'valid-parentheses', title: 'Valid Parentheses', difficulty: Difficulty.EASY, topicSlug: 'stacks-queues',
    tags: ['stack', 'string'], leetcodeUrl: 'https://leetcode.com/problems/valid-parentheses/',
    hint: 'Read one line of brackets ()[]{}. Print true if every bracket is correctly matched and nested, else false.',
    statement: '# Valid Parentheses\n\nGiven a string of brackets containing only `()[]{}`, print `true` if the brackets are correctly matched and nested, otherwise `false`.\n\n## Input\n- A single line containing the bracket string.\n\n## Output\n- `true` or `false` (lowercase).',
    constraints: '`1 <= length <= 10^4`.',
    samples: [{ input: '()[]{}', output: 'true' }],
    hidden: [{ input: '(]', output: 'false' }, { input: '([{}])', output: 'true' }],
  },

  // ---- Trees ----
  {
    slug: 'tree-height', title: 'Height of a Rooted Tree', difficulty: Difficulty.MEDIUM, topicSlug: 'trees',
    tags: ['tree', 'dfs', 'bfs'],
    hint: 'Line 1: n. Next n-1 lines: an edge u v (1-indexed). Root is node 1. Print the height = max edges from root to any node.',
    statement: '# Height of a Rooted Tree\n\nYou are given a tree with `n` nodes (numbered `1..n`) and `n-1` undirected edges. Treating node `1` as the root, print the **height**: the number of edges on the longest path from the root to any node.\n\n## Input\n- Line 1: integer `n`\n- Next `n-1` lines: two integers `u v` (an edge)\n\n## Output\n- One integer: the height (`0` if `n == 1`).',
    constraints: '`1 <= n <= 10^5`. The input forms a valid tree.',
    samples: [{ input: '3\n1 2\n1 3', output: '1' }],
    hidden: [{ input: '1', output: '0' }, { input: '4\n1 2\n2 3\n3 4', output: '3' }],
  },

  // ---- Graphs ----
  {
    slug: 'connected-components', title: 'Connected Components', difficulty: Difficulty.MEDIUM, topicSlug: 'graphs',
    tags: ['graph', 'dfs', 'union-find'],
    hint: 'Line 1: n. Line 2: m. Next m lines: an undirected edge u v (1-indexed). Print the number of connected components.',
    statement: '# Connected Components\n\nGiven an undirected graph with `n` nodes (`1..n`) and `m` edges, print the number of **connected components**.\n\n## Input\n- Line 1: integer `n`\n- Line 2: integer `m`\n- Next `m` lines: two integers `u v` (an edge)\n\n## Output\n- One integer: the component count.',
    constraints: '`1 <= n <= 10^5`, `0 <= m <= 2*10^5`.',
    samples: [{ input: '5\n2\n1 2\n3 4', output: '3' }],
    hidden: [{ input: '3\n0', output: '3' }, { input: '4\n4\n1 2\n2 3\n3 4\n4 1', output: '1' }],
  },

  // ---- Dynamic Programming ----
  {
    slug: 'climbing-stairs', title: 'Climbing Stairs', difficulty: Difficulty.EASY, topicSlug: 'dynamic-programming',
    tags: ['dynamic-programming', 'math'], leetcodeUrl: 'https://leetcode.com/problems/climbing-stairs/',
    hint: 'Read n. You can climb 1 or 2 steps at a time. Print the number of distinct ways to reach the top.',
    statement: '# Climbing Stairs\n\nYou are climbing a staircase with `n` steps. Each move you may climb `1` or `2` steps. Print the number of **distinct ways** to reach the top.\n\n## Input\n- A single integer `n`.\n\n## Output\n- One integer: the number of ways.',
    constraints: '`1 <= n <= 40`.',
    samples: [{ input: '3', output: '3' }],
    hidden: [{ input: '1', output: '1' }, { input: '5', output: '8' }],
  },
  {
    slug: 'coin-change', title: 'Coin Change (Min Coins)', difficulty: Difficulty.MEDIUM, topicSlug: 'dynamic-programming',
    tags: ['dynamic-programming', 'knapsack'], leetcodeUrl: 'https://leetcode.com/problems/coin-change/',
    hint: 'Line 1: amount. Line 2: k (coin types). Line 3: k coin values. Print min coins to make amount, or -1.',
    statement: '# Coin Change (Min Coins)\n\nGiven an `amount` and `k` coin denominations (unlimited supply of each), print the **minimum number of coins** needed to make `amount`, or `-1` if impossible.\n\n## Input\n- Line 1: integer `amount`\n- Line 2: integer `k`\n- Line 3: `k` space-separated coin values\n\n## Output\n- One integer: minimum coins, or `-1`.',
    constraints: '`0 <= amount <= 10^4`, `1 <= k <= 12`.',
    samples: [{ input: '11\n3\n1 2 5', output: '3' }],
    hidden: [{ input: '0\n1\n1', output: '0' }, { input: '3\n1\n2', output: '-1' }],
  },
];

async function main() {
  const topicId: Record<string, string> = {};
  for (const t of topics) {
    const rec = await prisma.topic.upsert({
      where: { slug: t.slug },
      update: { name: t.name, description: t.description, order: t.order },
      create: t,
    });
    topicId[t.slug] = rec.id;
  }

  for (const l of lessons) {
    await prisma.lesson.upsert({
      where: { slug: l.slug },
      update: { title: l.title, contentMarkdown: l.content, order: l.order, estMinutes: l.estMinutes, topicId: topicId[l.topicSlug] },
      create: { slug: l.slug, title: l.title, contentMarkdown: l.content, order: l.order, estMinutes: l.estMinutes, topicId: topicId[l.topicSlug] },
    });
  }

  for (const p of problems) {
    const tagConnect = p.tags.map((name) => ({ where: { name }, create: { name } }));
    const rec = await prisma.problem.upsert({
      where: { slug: p.slug },
      update: {
        title: p.title, difficulty: p.difficulty, statementMarkdown: p.statement,
        constraints: p.constraints, leetcodeUrl: p.leetcodeUrl, isPublished: true,
        topicId: topicId[p.topicSlug], tags: { set: [], connectOrCreate: tagConnect },
      },
      create: {
        slug: p.slug, title: p.title, difficulty: p.difficulty, statementMarkdown: p.statement,
        constraints: p.constraints, leetcodeUrl: p.leetcodeUrl, isPublished: true,
        topicId: topicId[p.topicSlug], tags: { connectOrCreate: tagConnect },
      },
    });

    // Recreate test cases + templates so the seed is idempotent.
    await prisma.testCase.deleteMany({ where: { problemId: rec.id } });
    await prisma.testCase.createMany({
      data: [
        ...p.samples.map((c, i) => ({ problemId: rec.id, input: c.input, expectedOutput: c.output, isSample: true, ordinal: i })),
        ...p.hidden.map((c, i) => ({ problemId: rec.id, input: c.input, expectedOutput: c.output, isSample: false, ordinal: 100 + i })),
      ],
    });

    await prisma.codeTemplate.deleteMany({ where: { problemId: rec.id } });
    await prisma.codeTemplate.createMany({
      data: templates(p.hint).map((t) => ({ problemId: rec.id, language: t.language, template: t.template })),
    });
  }

  // Sample contests (Phase 2). Idempotent: upsert by slug, recreate problem links.
  const seedContest = async (
    slug: string,
    title: string,
    startInMs: number,
    slugs: string[],
    status: ContestStatus = ContestStatus.SCHEDULED,
  ) => {
    const startsAt = new Date(Date.now() + startInMs);
    const endsAt = new Date(Date.now() + startInMs + 2 * 60 * 60 * 1000);
    const contest = await prisma.contest.upsert({
      where: { slug },
      update: { title, status, startsAt, endsAt },
      create: { slug, title, startsAt, endsAt, status },
    });
    await prisma.contestProblem.deleteMany({ where: { contestId: contest.id } });
    for (let i = 0; i < slugs.length; i++) {
      const pr = await prisma.problem.findUnique({ where: { slug: slugs[i] } });
      if (pr) {
        await prisma.contestProblem.create({
          data: { contestId: contest.id, problemId: pr.id, points: 100 * (i + 1), ordinal: i },
        });
      }
    }
  };

  await seedContest('weekly-1', 'AlgoArena Weekly #1', 24 * 60 * 60 * 1000, [
    'sum-of-array',
    'max-subarray-sum',
  ]);
  await seedContest('weekly-2', 'AlgoArena Weekly #2', 48 * 60 * 60 * 1000, [
    'valid-parentheses',
    'middle-of-linked-list',
    'tree-height',
    'connected-components',
    'coin-change',
  ]);

  // Live-now contest for immediate testing: window is [now-1h, now+1h], status LIVE.
  // Join it, submit to a listed problem within the window, and standings update live.
  // (The auto-finalize scheduler will finalize it once its endsAt passes.)
  await seedContest(
    'live-now',
    'AlgoArena Live Test',
    -60 * 60 * 1000,
    ['sum-of-array', 'count-distinct', 'valid-parentheses'],
    ContestStatus.LIVE,
  );

  // ---- Test users + a scored live contest so finalize yields real Glicko-2 deltas ----
  // Glicko-2 needs >= 2 participants; we seed Alice (2 solves, rank 1) above Bob (1 solve, rank 2).
  const seedUser = (
    email: string,
    handle: string,
    name: string,
    googleId: string,
    role: Role = Role.USER,
  ) =>
    prisma.user.upsert({
      where: { email },
      update: { handle, name, role },
      create: { email, handle, name, googleId, role },
    });
  const alice = await seedUser('alice@algoarena.dev', 'alice', 'Alice Tester', 'seed-alice', Role.ADMIN);
  const bob = await seedUser('bob@algoarena.dev', 'bob', 'Bob Tester', 'seed-bob');

  const liveContest = await prisma.contest.findUnique({ where: { slug: 'live-now' } });
  if (liveContest) {
    for (const u of [alice, bob]) {
      await prisma.contestParticipation.upsert({
        where: { contestId_userId: { contestId: liveContest.id, userId: u.id } },
        update: {},
        create: { contestId: liveContest.id, userId: u.id },
      });
    }
    const sumP = await prisma.problem.findUnique({ where: { slug: 'sum-of-array' } });
    const cntP = await prisma.problem.findUnique({ where: { slug: 'count-distinct' } });
    const solvedAt = new Date(Date.now() - 30 * 60 * 1000); // inside the live window
    const seedAccepted = async (userId: string, problemId: string) => {
      // idempotent: clear this user's seeded submissions for the problem, then recreate
      await prisma.submission.deleteMany({ where: { userId, problemId, contestId: liveContest.id } });
      await prisma.submission.create({
        data: {
          userId,
          problemId,
          contestId: liveContest.id,
          language: Language.PYTHON,
          sourceCode: '# seeded solve',
          status: SubmissionStatus.ACCEPTED,
          passedCount: 1,
          totalCount: 1,
          createdAt: solvedAt,
        },
      });
    };
    if (sumP && cntP) {
      await seedAccepted(alice.id, sumP.id); // Alice: 2 solves -> rank 1
      await seedAccepted(alice.id, cntP.id);
      await seedAccepted(bob.id, sumP.id); //   Bob: 1 solve  -> rank 2
    }
  }

  // ---- Phase 3: interactive design modules (HLD / LLD / system design) ----
  const designModules = [
    {
      slug: 'hld-url-shortener',
      type: DesignType.HLD,
      order: 1,
      title: 'Design a URL Shortener',
      contentMarkdown: `# Design a URL Shortener (HLD)

Design a service like TinyURL: given a long URL, return a short alias; visiting the alias redirects to the original. Write your own answer for each section, then compare with a reference.

## 1. Functional requirements
- Create a short URL for a long URL (optionally a custom alias).
- Redirect a short URL to its long URL.
- Optional: expiry and click analytics.

## 2. Non-functional requirements
- High availability; redirects are read-heavy (often 100:1 read:write).
- Low-latency redirects; short links effectively never change.

## 3. API
- POST /shorten { longUrl, customAlias?, ttl? } -> { shortUrl }
- GET /{alias} -> 301/302 redirect

## 4. Data model
- alias (PK) -> longUrl, createdAt, expiresAt, ownerId.
- Key strategy: base62 of a counter, hash(longUrl) truncated, or a key-generation service handing out unused keys.

## 5. High-level architecture
- Stateless API tier behind a load balancer.
- Key-generation service; partitioned KV/DB store; cache for hot aliases; CDN for popular redirects.

## 6. Scaling and bottlenecks
- Shard by alias; cache in front of the store; a KGS avoids collisions; background job purges expired links.

## 7. Tradeoffs to discuss
- Counter+base62 (short, guessable) vs hash (opaque, needs collision handling).
- 301 (cacheable, fewer analytics) vs 302 (every hit reaches you).

## What strong answers cover
A capacity estimate (writes/day -> key length), an explicit key-generation strategy, caching + read/write split, and at least one clear tradeoff.`,
    },
    {
      slug: 'lld-parking-lot',
      type: DesignType.LLD,
      order: 2,
      title: 'Design a Parking Lot (LLD)',
      contentMarkdown: `# Design a Parking Lot (LLD)

Model the classes and relationships for a multi-floor parking lot. Focus on object-oriented design, not distributed systems.

## 1. Functional requirements
- Multiple floors; spots of different sizes (motorcycle, compact, large).
- On entry, assign the smallest available spot that fits; free it on exit.
- Issue a ticket on entry; compute a fee on exit.

## 2. Core entities
- ParkingLot has many Floor; Floor has many ParkingSpot.
- Vehicle (abstract) -> Motorcycle, Car, Bus, each with a size.
- ParkingSpot with a canFit(vehicle) rule.
- Ticket (entryTime, spot, vehicle) and a pricing Strategy.

## 3. Key behaviors
- parkVehicle(vehicle) -> Ticket (or reject if full).
- unparkVehicle(ticket) -> fee.
- findSpot(vehicle): first-fit by size.

## 4. Patterns to consider
- Strategy for pricing (hourly / flat / tiered).
- Factory for creating spots and vehicles.

## 5. Concurrency
- Spot assignment must be atomic so two cars never get the same spot (lock per floor, or an atomic claim on the spot).

## 6. Tradeoffs to discuss
- One ParkingSpot class with a size field vs a subclass per size.
- Central availability counter vs scanning floors.

## What strong answers cover
A clean class model (composition where sensible), an extensible pricing Strategy, and an explicit answer for concurrent spot assignment.`,
    },
    {
      slug: 'sd-news-feed',
      type: DesignType.SYSTEM_DESIGN,
      order: 3,
      title: 'Design a News Feed',
      contentMarkdown: `# Design a News Feed (System Design)

Design the feed for a social app: users follow others and see a feed of their recent posts.

## 1. Functional requirements
- Post content; follow / unfollow users.
- Fetch a user's home feed (recent posts from followees), paginated.

## 2. Non-functional requirements
- Feed reads are very hot and latency-sensitive.
- Eventual consistency is acceptable (a new post may appear a few seconds late).

## 3. API
- POST /posts { content }; GET /feed?cursor=... -> posts
- POST /follow { userId }; DELETE /follow/{userId}

## 4. The core decision: fan-out on write vs on read
- Push (fan-out on write): on post, append the post id to each follower's feed. Fast reads, expensive for celebrities.
- Pull (fan-out on read): assemble the feed at read time from followees. Cheap writes, slower reads.
- Hybrid: push for most, pull for high-follower accounts.

## 5. Data model
- posts(id, authorId, content, createdAt); follows(followerId, followeeId).
- Per-user feed cache: a capped list of recent post ids (e.g. in Redis).

## 6. Scaling and bottlenecks
- The celebrity problem (millions of followers) -> hybrid fan-out.
- Cache the feed; paginate with a cursor (createdAt/id), not an offset.

## 7. Tradeoffs to discuss
- Write amplification (push) vs read amplification (pull).
- Chronological vs ML-ranked feed and the added complexity.

## What strong answers cover
An explicit fan-out choice with the celebrity caveat, cursor-based pagination, and where caching lives.`,
    },
    {
      slug: 'hld-rate-limiter',
      type: DesignType.HLD,
      order: 4,
      title: 'Design a Rate Limiter',
      contentMarkdown: `# Design a Rate Limiter (HLD)

Design a service that limits how many requests a client may make in a time window (e.g. 100 req/min per API key), protecting APIs from abuse and overload.

## 1. Functional requirements
- Allow or reject a request for a given client key against a configured limit.
- Per-key limits and different rules per route.
- Return remaining quota / retry-after to the caller.

## 2. Non-functional requirements
- Very low added latency (the check runs on every request).
- Highly available; fail-open vs fail-closed is a deliberate choice.
- Accurate under concurrency across many app hosts.

## 3. API
- allow(key, route) -> { allowed, remaining, resetAt }
- Usually embedded as middleware / a sidecar, not a public endpoint.

## 4. Algorithms (pick one, know the trade)
- Fixed window counter: simple, but allows bursts at window edges.
- Sliding window log / counter: smoother, more memory.
- Token bucket: allows bursts up to a cap, refills at a steady rate (common default).
- Leaky bucket: smooths output to a constant rate.

## 5. Architecture
- Counters live in a fast shared store (e.g. Redis) so all app hosts share one tally.
- Atomic increment + expiry (INCR + EXPIRE, or a Lua script) to avoid races.
- Optional local in-memory pre-check; the shared store stays the source of truth.

## 6. Scaling and bottlenecks
- The counter store is the hot path; shard by key, pipeline requests.
- Store outage: decide fail-open (availability) vs fail-closed (protection).
- Clock skew across hosts shifts window boundaries.

## 7. Tradeoffs to discuss
- Accuracy vs memory (log vs counter) and vs latency (local vs shared).
- Fail-open vs fail-closed on store failure.

## What strong answers cover
A named algorithm with its burst behavior, an atomic shared-counter design, and an explicit fail-open/closed decision.`,
    },
    {
      slug: 'sd-chat-system',
      type: DesignType.SYSTEM_DESIGN,
      order: 5,
      title: 'Design a Chat System',
      contentMarkdown: `# Design a Chat System (System Design)

Design 1:1 and group messaging (like WhatsApp / Messenger): send messages, deliver in real time, show receipts, and keep history.

## 1. Functional requirements
- Send/receive 1:1 and group messages in near real time.
- Message history + ordering per conversation.
- Delivery and read receipts; online / last-seen presence.

## 2. Non-functional requirements
- Low-latency delivery; highly available.
- Ordered, exactly-once-feeling delivery per conversation (client dedupe).
- Scale to millions of concurrent long-lived connections.

## 3. API / transport
- Persistent connection (WebSocket) for push; REST for history/backfill.
- sendMessage(conversationId, body, clientMsgId); GET /conversations/:id/messages?cursor=...

## 4. Data model
- messages(conversationId, messageId (time-sortable, e.g. ULID/snowflake), senderId, body, createdAt).
- conversations + membership; per-user delivery/read cursors.

## 5. Architecture
- Stateless gateway holds the WebSocket; a session registry maps userId -> connected gateway.
- Persist the message first, then fan out to online members; offline members pull on reconnect.
- A pub/sub or queue routes each message to the gateway holding the recipient connection.

## 6. Scaling and bottlenecks
- Millions of open sockets -> many gateway hosts + a fast presence/session store.
- Large group fan-out (the big-group problem) -> fan-out on read for large groups.
- Ordering via time-sortable ids; dedupe with clientMsgId.

## 7. Tradeoffs to discuss
- WebSocket (stateful, push) vs long-poll (simpler, heavier).
- Fan-out on write vs read for large groups.
- Store-then-deliver (durable) vs deliver-then-store (faster, riskier).

## What strong answers cover
The connection/session-registry model, ordered time-sortable ids, an offline-delivery path, and a large-group fan-out decision.`,
    },
    {
      slug: 'sd-kv-store',
      type: DesignType.SYSTEM_DESIGN,
      order: 6,
      title: 'Design a Distributed Key-Value Store',
      contentMarkdown: `# Design a Distributed Key-Value Store (System Design)

Design a horizontally scalable key-value store (like DynamoDB / Cassandra): put(key, value) and get(key) across many nodes, tolerant to node failure.

## 1. Functional requirements
- get(key) / put(key, value) / delete(key).
- Data spread across many nodes; survives node loss.

## 2. Non-functional requirements
- High availability and partition tolerance (AP by default; tunable consistency).
- Low latency; scale horizontally by adding nodes.
- Durable writes.

## 3. API
- put(key, value) -> ok; get(key) -> value; delete(key).
- Optional: tunable read/write consistency per request.

## 4. Partitioning + replication
- Consistent hashing (with virtual nodes) places keys and rebalances on membership change.
- Replicate each key to N nodes (a preference list); read from R, write to W.
- Quorum: R + W > N gives strong-ish consistency; smaller R/W favors latency/availability.

## 5. Consistency + conflicts
- Eventual consistency by default; resolve conflicts via version vectors or last-writer-wins.
- Anti-entropy (Merkle trees) + hinted handoff repair divergence after failures.

## 6. Scaling and bottlenecks
- Hot keys / hot partitions -> more virtual nodes, split ranges.
- Membership + failure detection via gossip.
- Data-movement cost when nodes join/leave (rebalancing).

## 7. Tradeoffs to discuss
- Consistency vs availability (CAP): tune R/W/N.
- LWW (simple, can lose writes) vs version vectors (correct, complex).

## What strong answers cover
Consistent hashing with virtual nodes, an N/R/W quorum with the R+W>N rule, and a conflict-resolution + anti-entropy strategy.`,
    },
  ];
  for (const m of designModules) {
    await prisma.designModule.upsert({
      where: { slug: m.slug },
      update: { title: m.title, type: m.type, order: m.order, contentMarkdown: m.contentMarkdown },
      create: m,
    });
  }

  // eslint-disable-next-line no-console
  console.log(
    `Seeded ${topics.length} topics, ${lessons.length} lessons, ${problems.length} problems, 3 contests, 2 test users, ${designModules.length} design modules.`,
  );
}

main()
  .catch((e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
