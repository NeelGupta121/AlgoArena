import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/prefs.dart';
import 'core/theme.dart';
import 'features/admin/admin_repository.dart';
import 'features/admin/admin_dashboard_screen.dart';
import 'features/admin/admin_problem_editor_screen.dart';
import 'features/admin/admin_topics_screen.dart';
import 'features/admin/admin_lesson_editor_screen.dart';
import 'features/admin/admin_design_editor_screen.dart';
import 'features/admin/admin_users_screen.dart';
import 'features/design/design_repository.dart';
import 'features/design/design_screen.dart';
import 'features/design/design_module_screen.dart';
import 'features/home/home_screen.dart';
import 'features/lessons/lessons_repository.dart';
import 'features/lessons/lessons_screen.dart';
import 'features/lessons/lesson_reader_screen.dart';
import 'features/problems/problems_repository.dart';
import 'features/profile/profile_repository.dart';
import 'features/profile/profile_screen.dart';

// Screenshot-only preview harness. Renders real screens with MOCKED providers —
// no backend, no auth, no go_router.
// Build:  flutter build web -t lib/preview_main.dart --web-renderer html
// Screen chosen by URL query param (one build serves all shots):
//   /?screen=list | module | home | lesson | learn | profile | admin | admin-problem
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final screen = Uri.base.queryParameters['screen'] ?? 'list';
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        designListProvider.overrideWith((ref) async => _sampleModules),
        designDetailProvider.overrideWith((ref, slug) async => _sampleDetail),
        problemsProvider.overrideWith((ref) async => _sampleProblems),
        lessonDetailProvider.overrideWith((ref, slug) async => _sampleLesson),
        lessonsProvider.overrideWith((ref) async => _sampleTopics),
        profileProvider.overrideWith((ref) async => _sampleProfile),
        // Admin authoring previews (no auth): force ADMIN + mock the list providers.
        isAdminProvider.overrideWithValue(true),
        adminTopicsProvider.overrideWith((ref) async => _sampleAdminTopics),
        adminLessonsProvider.overrideWith((ref) async => _sampleAdminLessons),
        adminProblemsProvider.overrideWith((ref) async => _sampleAdminProblems),
        adminDesignProvider.overrideWith((ref) async => _sampleAdminDesign),
        adminUsersProvider.overrideWith((ref) async => _sampleAdminUsers),
      ],
      child: _PreviewApp(screen: screen),
    ),
  );
}

final _sampleModules = <DesignModuleSummary>[
  DesignModuleSummary(slug: 'hld-url-shortener', title: 'Design a URL Shortener', type: 'HLD', attempts: 2, bestScore: 71),
  DesignModuleSummary(slug: 'lld-parking-lot', title: 'Design a Parking Lot', type: 'LLD', attempts: 0),
  DesignModuleSummary(slug: 'sd-news-feed', title: 'Design a News Feed', type: 'SYSTEM_DESIGN', attempts: 1, bestScore: 57),
];

final _sampleDetail = DesignDetail(
  slug: 'hld-url-shortener',
  title: 'Design a URL Shortener',
  type: 'HLD',
  latestSubmission: null,
  contentMarkdown: '# Design a URL Shortener (HLD)\n\nDesign a service like TinyURL.\n\n'
      '## 1. Functional requirements\n- Create a short URL.\n- Redirect to the long URL.\n',
);

final _sampleProblems = <ProblemSummary>[
  ProblemSummary(slug: 'two-sum-indices', title: 'Two Sum (Indices)', difficulty: 'EASY', topic: 'Arrays'),
  ProblemSummary(slug: 'valid-parentheses', title: 'Valid Parentheses', difficulty: 'EASY', topic: 'Stacks & Queues'),
  ProblemSummary(slug: 'coin-change', title: 'Coin Change (Min Coins)', difficulty: 'MEDIUM', topic: 'Dynamic Programming'),
];

final _sampleLesson = LessonDetail(
  slug: 'arrays-two-pointers',
  title: 'Two Pointers',
  topicName: 'Arrays',
  estMinutes: 9,
  completed: false,
  contentMarkdown: '# Two Pointers\n\nWalk two indices through a sequence to avoid a nested loop.\n\n'
      '## When to use\n- Pair-sum in a sorted array\n- In-place partitioning\n- Detecting cycles\n',
  relatedProblems: [
    RelatedProblem(slug: 'two-sum-indices', title: 'Two Sum (Indices)', difficulty: 'EASY'),
    RelatedProblem(slug: 'sum-of-array', title: 'Sum of Array', difficulty: 'EASY'),
    RelatedProblem(slug: 'max-subarray-sum', title: 'Maximum Subarray Sum', difficulty: 'MEDIUM'),
  ],
);

// Mixed completion so the progress bars show partial / full / empty.
final _sampleTopics = <TopicLessons>[
  TopicLessons(slug: 'arrays', name: 'Arrays', description: 'Contiguous memory, O(1) index access.', lessons: [
    LessonSummary(slug: 'arrays-intro', title: 'Arrays 101', estMinutes: 8, completed: true),
    LessonSummary(slug: 'arrays-two-pointers', title: 'Two Pointers', estMinutes: 9, completed: true),
    LessonSummary(slug: 'arrays-prefix-sums', title: 'Prefix Sums', estMinutes: 8, completed: false),
  ]),
  TopicLessons(slug: 'strings', name: 'Strings', description: 'Text processing patterns.', lessons: [
    LessonSummary(slug: 'strings-intro', title: 'Strings 101', estMinutes: 7, completed: true),
    LessonSummary(slug: 'strings-sliding-window', title: 'Sliding Window', estMinutes: 10, completed: true),
  ]),
  TopicLessons(slug: 'graphs', name: 'Graphs', description: 'Nodes, edges, traversals.', lessons: [
    LessonSummary(slug: 'graphs-intro', title: 'Graphs', estMinutes: 9, completed: false),
    LessonSummary(slug: 'graphs-bfs-dfs', title: 'BFS & DFS', estMinutes: 11, completed: false),
  ]),
];

final _sampleProfile = Profile(
  name: 'Alex Rivera',
  handle: 'alex',
  avatarUrl: null,
  streakCount: 5,
  rating: 1560,
  rank: 3,
  solvedCount: 12,
  solved: [
    SolvedProblem(slug: 'two-sum-indices', title: 'Two Sum (Indices)', difficulty: 'EASY'),
    SolvedProblem(slug: 'valid-parentheses', title: 'Valid Parentheses', difficulty: 'EASY'),
    SolvedProblem(slug: 'coin-change', title: 'Coin Change (Min Coins)', difficulty: 'MEDIUM'),
  ],
);

final _sampleAdminTopics = <AdminTopic>[
  AdminTopic(id: 't1', slug: 'arrays', name: 'Arrays', description: 'Contiguous memory, indexing, two-pointers.', order: 1, lessonCount: 3, problemCount: 4),
  AdminTopic(id: 't2', slug: 'strings', name: 'Strings', description: 'Parsing and manipulation.', order: 2, lessonCount: 2, problemCount: 2),
  AdminTopic(id: 't3', slug: 'graphs', name: 'Graphs', description: 'BFS, DFS, connectivity.', order: 3, lessonCount: 2, problemCount: 2),
  AdminTopic(id: 't4', slug: 'dynamic-programming', name: 'Dynamic Programming', description: 'Overlapping subproblems.', order: 4, lessonCount: 2, problemCount: 3),
];

final _sampleAdminLessons = <AdminLessonRow>[
  AdminLessonRow(id: 'l1', slug: 'arrays-intro', title: 'Arrays 101', topicName: 'Arrays', estMinutes: 8),
  AdminLessonRow(id: 'l2', slug: 'arrays-two-pointers', title: 'Two Pointers', topicName: 'Arrays', estMinutes: 9),
];

final _sampleAdminProblems = <AdminProblemRow>[
  AdminProblemRow(id: 'p1', slug: 'two-sum', title: 'Two Sum', difficulty: 'EASY', isPublished: true, topicName: 'Arrays', testCaseCount: 4),
  AdminProblemRow(id: 'p2', slug: 'coin-change', title: 'Coin Change', difficulty: 'MEDIUM', isPublished: false, topicName: 'Dynamic Programming', testCaseCount: 6),
];

final _sampleAdminDesign = <AdminDesignRow>[
  AdminDesignRow(id: 'd1', slug: 'hld-url-shortener', title: 'Design a URL Shortener', type: 'HLD', order: 1),
  AdminDesignRow(id: 'd2', slug: 'lld-parking-lot', title: 'Design a Parking Lot', type: 'LLD', order: 2),
];

final _sampleAdminUsers = <AdminUser>[
  AdminUser(id: 'u1', email: 'alice@algoarena.dev', handle: 'alice', name: 'Alice Rivera', role: 'ADMIN'),
  AdminUser(id: 'u2', email: 'bob@algoarena.dev', handle: 'bob', name: 'Bob Chen', role: 'USER'),
  AdminUser(id: 'u3', email: 'carol@algoarena.dev', handle: 'carol', name: 'Carol Nguyen', role: 'USER'),
];

class _PreviewApp extends StatelessWidget {
  const _PreviewApp({required this.screen});
  final String screen;

  @override
  Widget build(BuildContext context) {
    final Widget home = switch (screen) {
      'module' => const DesignModuleScreen(slug: 'hld-url-shortener'),
      'home' => const HomeScreen(),
      'lesson' => const LessonReaderScreen(slug: 'arrays-two-pointers'),
      'learn' => const LessonsScreen(),
      'profile' => const ProfileScreen(),
      'admin' => const AdminDashboardScreen(),
      'admin-problem' => const AdminProblemEditorScreen(),
      'lesson-editor' => const AdminLessonEditorScreen(),
      'design-editor' => const AdminDesignEditorScreen(),
      'users' => const AdminUsersScreen(),
      'topics-dialog' => Scaffold(
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: TopicEditorDialog(topic: _sampleAdminTopics.first),
            ),
          ),
        ),
      _ => const DesignScreen(),
    };
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: home,
    );
  }
}
