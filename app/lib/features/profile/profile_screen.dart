import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/theme_controller.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/staggered_item.dart';
import '../../core/widgets/tap_scale.dart';
import '../auth/auth_controller.dart';
import '../admin/admin_repository.dart';
import '../lessons/lessons_repository.dart';
import 'profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  IconData _themeIcon(ThemeMode m) => switch (m) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profileProvider);
    final mode = ref.watch(themeModeProvider);
    final isAdmin = ref.watch(isAdminProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(_themeIcon(mode)),
            onPressed: () => ref.read(themeModeProvider.notifier).cycle(),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load profile',
          message: '$e',
        ),
        data: (p) => RefreshIndicator(
          onRefresh: () => ref.refresh(profileProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _header(context, p),
              _stats(context, p),
              if (isAdmin) _adminEntry(context),
              const _LearningProgress(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Text('Solved problems', style: Theme.of(context).textTheme.titleLarge),
              ),
              if (p.solved.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No solved problems yet — go crush one!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                )
              else
                for (var i = 0; i < p.solved.length; i++)
                  StaggeredItem(
                    index: i,
                    animationKey: 'solved:${p.solved[i].slug}',
                    child: _solvedTile(context, p.solved[i]),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, Profile p) {
    final initial = (p.name.isNotEmpty ? p.name[0] : '?').toUpperCase();
    final hasAvatar = p.avatarUrl != null && p.avatarUrl!.isNotEmpty;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: AppColors.brand, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white24,
            backgroundImage: hasAvatar ? NetworkImage(p.avatarUrl!) : null,
            child: hasAvatar
                ? null
                : Text(initial,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                Text('@${p.handle}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
                const _LessonsBadge(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats(BuildContext context, Profile p) {
    final scheme = Theme.of(context).colorScheme;
    Widget tile(String label, String value, IconData icon, Color color) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 6),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5)),
              ],
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          tile('Rating', '${p.rating}', Icons.military_tech_rounded, AppColors.primary),
          tile('Rank', p.rank != null ? '#${p.rank}' : '—', Icons.leaderboard_rounded,
              AppColors.secondary),
          tile('Streak', '${p.streakCount}', Icons.local_fire_department_rounded, AppColors.medium),
          tile('Solved', '${p.solvedCount}', Icons.check_circle_rounded, AppColors.easy),
        ],
      ),
    );
  }

  Widget _adminEntry(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TapScale(
      onTap: () => context.push('/admin'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded,
                  color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Content admin',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 3),
                  Text('Add & edit lessons, problems, design modules',
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _solvedTile(BuildContext context, SolvedProblem s) {
    return TapScale(
      onTap: () => context.push('/problem/${s.slug}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.easy),
            const SizedBox(width: 14),
            Expanded(
              child: Text(s.title,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            ),
            const SizedBox(width: 8),
            DifficultyChip(s.difficulty),
          ],
        ),
      ),
    );
  }
}


class _LearningProgress extends ConsumerWidget {
  const _LearningProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topics = ref.watch(lessonsProvider).valueOrNull;
    if (topics == null || topics.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Text('Learning progress', style: Theme.of(context).textTheme.titleLarge),
        ),
        for (final t in topics) _TopicProgressRow(topic: t),
      ],
    );
  }
}

class _TopicProgressRow extends StatelessWidget {
  const _TopicProgressRow({required this.topic});
  final TopicLessons topic;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = topic.lessons.length;
    final done = topic.lessons.where((l) => l.completed).length;
    final allDone = total > 0 && done == total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(topic.name,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              ),
              Text('$done/$total',
                  style: TextStyle(
                    color: allDone ? AppColors.easy : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  )),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(allDone ? AppColors.easy : AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}


/// Overall lessons-completed badge for the profile header (sums across topics).
class _LessonsBadge extends ConsumerWidget {
  const _LessonsBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topics = ref.watch(lessonsProvider).valueOrNull;
    if (topics == null) return const SizedBox.shrink();
    var done = 0;
    var total = 0;
    for (final t in topics) {
      total += t.lessons.length;
      done += t.lessons.where((l) => l.completed).length;
    }
    if (total == 0) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.menu_book_rounded, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text('$done/$total lessons',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ],
      ),
    );
  }
}
