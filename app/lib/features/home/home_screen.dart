import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/theme_controller.dart';
import '../../core/widgets/brand_header.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/staggered_item.dart';
import '../../core/widgets/tap_scale.dart';
import '../auth/auth_controller.dart';
import '../problems/problems_repository.dart';
import '../review/review_repository.dart';
import '../../core/main_shell.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  IconData _themeIcon(ThemeMode m) => switch (m) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final problems = ref.watch(problemsProvider);
    final mode = ref.watch(themeModeProvider);
    final dueCount = ref.watch(reviewQueueProvider).valueOrNull?.length ?? 0;

    return Scaffold(
      body: Column(
        children: [
          BrandHeader(
            title: 'Hi, ${user?.name ?? 'there'} 👋',
            subtitle: 'Ready to level up your DSA skills?',
            actions: [
              IconButton(
                tooltip: 'Toggle theme',
                icon: Icon(_themeIcon(mode), color: Colors.white),
                onPressed: () => ref.read(themeModeProvider.notifier).cycle(),
              ),
            ],
          ),
          Expanded(
            child: problems.when(
              loading: () => const SkeletonList(),
              error: (e, _) => EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load problems',
                message: '$e',
              ),
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      icon: Icons.inbox_rounded,
                      title: 'No problems yet',
                      message: 'Seed the database to start practicing.',
                    )
                  : RefreshIndicator(
                      onRefresh: () {
                        ref.invalidate(reviewQueueProvider);
                        return ref.refresh(problemsProvider.future);
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 16, bottom: 24),
                        children: [
                          if (dueCount > 0) _ReviewBanner(count: dueCount),
                          const _QuickLinks(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                            child: Text('Problems',
                                style: Theme.of(context).textTheme.titleLarge),
                          ),
                          for (var i = 0; i < items.length; i++)
                            StaggeredItem(
                              index: i,
                              animationKey: 'home:${items[i].slug}',
                              child: _ProblemCard(problem: items[i]),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/review'),
          child: Ink(
            decoration: BoxDecoration(
              gradient: AppColors.brand,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.replay_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$count ${count == 1 ? 'problem' : 'problems'} due for review',
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                        const Text('Keep your memory sharp — review now',
                            style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({required this.problem});
  final ProblemSummary problem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.difficulty(problem.difficulty);
    return TapScale(
      onTap: () => context.push('/problem/${problem.slug}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.code_rounded, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(problem.title,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
                  if (problem.topic != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(problem.topic!,
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            DifficultyChip(problem.difficulty),
          ],
        ),
      ),
    );
  }
}


class _QuickLinks extends ConsumerWidget {
  const _QuickLinks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void go(int tab) => ref.read(mainTabProvider.notifier).state = tab;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text('Quick links', style: Theme.of(context).textTheme.titleLarge),
          ),
          Row(
            children: [
              _QuickCard(
                  icon: Icons.architecture_rounded,
                  label: 'Design',
                  color: AppColors.pink,
                  onTap: () => go(2)),
              const SizedBox(width: 10),
              _QuickCard(
                  icon: Icons.menu_book_rounded,
                  label: 'Learn',
                  color: AppColors.primary,
                  onTap: () => go(1)),
              const SizedBox(width: 10),
              _QuickCard(
                  icon: Icons.emoji_events_rounded,
                  label: 'Contests',
                  color: AppColors.secondary,
                  onTap: () => go(3)),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TapScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
