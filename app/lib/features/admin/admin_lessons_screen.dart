import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/tap_scale.dart';
import '../lessons/lessons_repository.dart';
import 'admin_repository.dart';

class AdminLessonsScreen extends ConsumerWidget {
  const AdminLessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminLessonsProvider);
    final scheme = Theme.of(context).colorScheme;

    Future<void> refreshAfter(Future<void> nav) async {
      await nav;
      ref.invalidate(adminLessonsProvider);
      ref.invalidate(lessonsProvider); // public Learn tab
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lessons')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => refreshAfter(context.push('/admin/lessons/new')),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New lesson'),
      ),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load lessons',
          message: adminErrorMessage(e),
        ),
        data: (lessons) {
          if (lessons.isEmpty) {
            return const EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'No lessons yet',
              message: 'Create a lesson under a topic.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(adminLessonsProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [
                for (final l in lessons)
                  TapScale(
                    onTap: () =>
                        refreshAfter(context.push('/admin/lessons/${l.id}/edit')),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600, fontSize: 15)),
                                const SizedBox(height: 4),
                                Text('${l.topicName}  ·  ${l.estMinutes} min  ·  ${l.slug}',
                                    style: TextStyle(
                                        color: scheme.onSurfaceVariant, fontSize: 12.5)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline_rounded),
                            color: AppColors.hard,
                            onPressed: () => _confirmDelete(context, ref, l),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AdminLessonRow l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete “${l.title}”?'),
        content: const Text('This removes the lesson and all learner progress on it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.hard),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteLesson(l.id);
      ref.invalidate(adminLessonsProvider);
      ref.invalidate(lessonsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Deleted “${l.title}”')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(adminErrorMessage(e))));
      }
    }
  }
}
