import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/tap_scale.dart';
import '../problems/problems_repository.dart';
import 'admin_repository.dart';

class AdminProblemsScreen extends ConsumerWidget {
  const AdminProblemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminProblemsProvider);
    final scheme = Theme.of(context).colorScheme;

    Future<void> refreshAfter(Future<void> nav) async {
      await nav;
      ref.invalidate(adminProblemsProvider);
      ref.invalidate(problemsProvider); // public Practice list
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Problems')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => refreshAfter(context.push('/admin/problems/new')),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New problem'),
      ),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load problems',
          message: adminErrorMessage(e),
        ),
        data: (problems) {
          if (problems.isEmpty) {
            return const EmptyState(
              icon: Icons.code_rounded,
              title: 'No problems yet',
              message: 'Create a problem with at least one test case.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(adminProblemsProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [
                for (final p in problems)
                  TapScale(
                    onTap: () =>
                        refreshAfter(context.push('/admin/problems/${p.id}/edit')),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(p.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600, fontSize: 15)),
                                    ),
                                    if (!p.isPublished) ...[
                                      const SizedBox(width: 8),
                                      const StatusPill('Draft', color: Color(0xFF94A3B8)),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    DifficultyChip(p.difficulty, small: true),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        '${p.topicName ?? 'No topic'} · ${p.testCaseCount} test${p.testCaseCount == 1 ? '' : 's'}',
                                        style: TextStyle(
                                            color: scheme.onSurfaceVariant, fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline_rounded),
                            color: AppColors.hard,
                            onPressed: () => _confirmDelete(context, ref, p),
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

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AdminProblemRow p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete “${p.title}”?'),
        content: const Text(
            'This removes the problem, its test cases/templates, and all submissions on it.'),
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
      await ref.read(adminRepositoryProvider).deleteProblem(p.id);
      ref.invalidate(adminProblemsProvider);
      ref.invalidate(problemsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Deleted “${p.title}”')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(adminErrorMessage(e))));
      }
    }
  }
}
