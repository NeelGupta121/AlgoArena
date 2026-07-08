import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'main_shell.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/login_screen.dart';
import '../features/problems/problem_detail_screen.dart';
import '../features/contests/contest_detail_screen.dart';
import '../features/review/review_screen.dart';
import '../features/lessons/lesson_reader_screen.dart';
import '../features/design/design_module_screen.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/admin_topics_screen.dart';
import '../features/admin/admin_lessons_screen.dart';
import '../features/admin/admin_lesson_editor_screen.dart';
import '../features/admin/admin_design_screen.dart';
import '../features/admin/admin_design_editor_screen.dart';
import '../features/admin/admin_problems_screen.dart';
import '../features/admin/admin_problem_editor_screen.dart';
import '../features/admin/admin_users_screen.dart';

/// Shared fade + subtle slide-up transition for every route.
CustomTransitionPage<void> _page(Widget child) => CustomTransitionPage<void>(
      child: child,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
                .animate(curved),
            child: child,
          ),
        );
      },
    );

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      if (auth.isLoading) return null;
      final loggedIn = auth.valueOrNull != null;
      final atLogin = state.matchedLocation == '/login';
      if (!loggedIn) return atLogin ? null : '/login';
      if (atLogin) return '/';
      // Harden the authoring surface: only ADMINs may reach /admin* (the entry
      // point is already hidden for others, and every /admin API is RolesGuard'd).
      if (state.matchedLocation.startsWith('/admin') &&
          !(auth.valueOrNull?.isAdmin ?? false)) {
        return '/';
      }
      return null;
    },
    routes: [
      // Home / Contests / Ranks / Profile live inside the bottom-nav shell.
      GoRoute(path: '/', pageBuilder: (_, __) => _page(const MainShell())),
      GoRoute(path: '/login', pageBuilder: (_, __) => _page(const LoginScreen())),
      // Detail screens are pushed full-screen on top of the shell.
      GoRoute(
        path: '/problem/:slug',
        pageBuilder: (_, state) =>
            _page(ProblemDetailScreen(slug: state.pathParameters['slug']!)),
      ),
      GoRoute(
        path: '/contest/:slug',
        pageBuilder: (_, state) =>
            _page(ContestDetailScreen(slug: state.pathParameters['slug']!)),
      ),
      GoRoute(path: '/review', pageBuilder: (_, __) => _page(const ReviewScreen())),
      GoRoute(
        path: '/lesson/:slug',
        pageBuilder: (_, state) =>
            _page(LessonReaderScreen(slug: state.pathParameters['slug']!)),
      ),
      GoRoute(
        path: '/design/:slug',
        pageBuilder: (_, state) =>
            _page(DesignModuleScreen(slug: state.pathParameters['slug']!)),
      ),
      // ---- Admin content authoring (ADMIN only; guarded above) ----
      GoRoute(path: '/admin', pageBuilder: (_, __) => _page(const AdminDashboardScreen())),
      GoRoute(
          path: '/admin/topics',
          pageBuilder: (_, __) => _page(const AdminTopicsScreen())),
      GoRoute(
          path: '/admin/lessons',
          pageBuilder: (_, __) => _page(const AdminLessonsScreen())),
      GoRoute(
          path: '/admin/lessons/new',
          pageBuilder: (_, __) => _page(const AdminLessonEditorScreen())),
      GoRoute(
          path: '/admin/lessons/:id/edit',
          pageBuilder: (_, state) =>
              _page(AdminLessonEditorScreen(id: state.pathParameters['id']))),
      GoRoute(
          path: '/admin/design',
          pageBuilder: (_, __) => _page(const AdminDesignScreen())),
      GoRoute(
          path: '/admin/design/new',
          pageBuilder: (_, __) => _page(const AdminDesignEditorScreen())),
      GoRoute(
          path: '/admin/design/:id/edit',
          pageBuilder: (_, state) =>
              _page(AdminDesignEditorScreen(id: state.pathParameters['id']))),
      GoRoute(
          path: '/admin/problems',
          pageBuilder: (_, __) => _page(const AdminProblemsScreen())),
      GoRoute(
          path: '/admin/problems/new',
          pageBuilder: (_, __) => _page(const AdminProblemEditorScreen())),
      GoRoute(
          path: '/admin/problems/:id/edit',
          pageBuilder: (_, state) =>
              _page(AdminProblemEditorScreen(id: state.pathParameters['id']))),
      GoRoute(
          path: '/admin/users',
          pageBuilder: (_, __) => _page(const AdminUsersScreen())),
    ],
  );
});
