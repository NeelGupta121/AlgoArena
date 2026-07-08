import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/staggered_item.dart';
import '../../core/widgets/tap_scale.dart';
import 'design_repository.dart';

String designTypeLabel(String t) => switch (t) {
      'HLD' => 'High-Level Design',
      'LLD' => 'Low-Level Design',
      'SYSTEM_DESIGN' => 'System Design',
      _ => t,
    };

Color designTypeColor(String t) => switch (t) {
      'HLD' => AppColors.primary,
      'LLD' => AppColors.secondary,
      'SYSTEM_DESIGN' => AppColors.pink,
      _ => AppColors.primary,
    };

class DesignScreen extends ConsumerWidget {
  const DesignScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(designListProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Design')),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load design modules',
          message: '$e',
        ),
        data: (mods) {
          if (mods.isEmpty) {
            return const EmptyState(
              icon: Icons.architecture_rounded,
              title: 'No design modules yet',
              message: 'Seed the database to add HLD / LLD exercises.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(designListProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                  child: Text(
                    'Practice system & low-level design. Write your answer per section, '
                    'self-assess against the rubric, and submit.',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
                  ),
                ),
                for (var i = 0; i < mods.length; i++)
                  StaggeredItem(
                    index: i,
                    animationKey: 'design:${mods[i].slug}',
                    child: _DesignTile(module: mods[i]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DesignTile extends StatelessWidget {
  const _DesignTile({required this.module});
  final DesignModuleSummary module;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = designTypeColor(module.type);
    return TapScale(
      onTap: () => context.push('/design/${module.slug}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.architecture_rounded, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(module.title,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StatusPill(designTypeLabel(module.type), color: color),
                      const SizedBox(width: 8),
                      Text(
                        module.attempts == 0
                            ? 'Not attempted'
                            : 'Best ${module.bestScore ?? 0}% · ${module.attempts} attempt${module.attempts == 1 ? '' : 's'}',
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
                      ),
                    ],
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
