import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/tap_scale.dart';
import '../design/design_repository.dart';
import '../design/design_screen.dart' show designTypeLabel, designTypeColor;
import 'admin_repository.dart';

class AdminDesignScreen extends ConsumerWidget {
  const AdminDesignScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminDesignProvider);
    final scheme = Theme.of(context).colorScheme;

    Future<void> refreshAfter(Future<void> nav) async {
      await nav;
      ref.invalidate(adminDesignProvider);
      ref.invalidate(designListProvider); // public Design tab
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Design modules')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => refreshAfter(context.push('/admin/design/new')),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New module'),
      ),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load design modules',
          message: adminErrorMessage(e),
        ),
        data: (mods) {
          if (mods.isEmpty) {
            return const EmptyState(
              icon: Icons.architecture_rounded,
              title: 'No design modules yet',
              message: 'Create an HLD / LLD / System-design exercise.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(adminDesignProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [
                for (final m in mods)
                  TapScale(
                    onTap: () => refreshAfter(context.push('/admin/design/${m.id}/edit')),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600, fontSize: 15)),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    StatusPill(designTypeLabel(m.type),
                                        color: designTypeColor(m.type)),
                                    const SizedBox(width: 8),
                                    Text(m.slug,
                                        style: TextStyle(
                                            color: scheme.onSurfaceVariant, fontSize: 12.5)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline_rounded),
                            color: AppColors.hard,
                            onPressed: () => _confirmDelete(context, ref, m),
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

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AdminDesignRow m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete “${m.title}”?'),
        content: const Text('This removes the module and all learner submissions on it.'),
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
      await ref.read(adminRepositoryProvider).deleteDesign(m.id);
      ref.invalidate(adminDesignProvider);
      ref.invalidate(designListProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Deleted “${m.title}”')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(adminErrorMessage(e))));
      }
    }
  }
}
