import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/staggered_item.dart';
import '../../core/widgets/tap_scale.dart';
import 'lessons_repository.dart';

class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(lessonsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load lessons',
          message: '$e',
        ),
        data: (topics) {
          if (topics.isEmpty) {
            return const EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'No lessons yet',
              message: 'Seed the database to add DSA lessons.',
            );
          }
          final children = <Widget>[];
          var idx = 0;
          for (final t in topics) {
            final done = t.lessons.where((l) => l.completed).length;
            children.add(_TopicHeader(
              name: t.name,
              description: t.description,
              done: done,
              total: t.lessons.length,
            ));
            for (final l in t.lessons) {
              children.add(StaggeredItem(
                index: idx++,
                animationKey: 'lesson:${l.slug}',
                child: _LessonTile(lesson: l),
              ));
            }
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(lessonsProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              children: children,
            ),
          );
        },
      ),
    );
  }
}

class _TopicHeader extends StatelessWidget {
  const _TopicHeader({
    required this.name,
    this.description,
    required this.done,
    required this.total,
  });
  final String name;
  final String? description;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allDone = total > 0 && done == total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: Theme.of(context).textTheme.titleLarge)),
              const SizedBox(width: 8),
              Text('$done/$total',
                  style: TextStyle(
                    color: allDone ? AppColors.easy : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  )),
              if (allDone) ...[
                const SizedBox(width: 4),
                const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.easy),
              ],
            ],
          ),
          if (description != null && description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(description!,
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
            ),
          const SizedBox(height: 8),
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

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson});
  final LessonSummary lesson;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TapScale(
      onTap: () => context.push('/lesson/${lesson.slug}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (lesson.completed ? AppColors.easy : AppColors.primary).withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                lesson.completed ? Icons.check_circle_rounded : Icons.menu_book_rounded,
                color: lesson.completed ? AppColors.easy : AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lesson.title,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('${lesson.estMinutes} min read',
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
