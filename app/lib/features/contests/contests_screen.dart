import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/staggered_item.dart';
import '../../core/widgets/tap_scale.dart';
import 'contests_repository.dart';

class ContestsScreen extends ConsumerWidget {
  const ContestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contests = ref.watch(contestsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Contests')),
      body: contests.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load contests',
          message: '$e',
        ),
        data: (items) => items.isEmpty
            ? const EmptyState(
                icon: Icons.emoji_events_rounded,
                title: 'No contests scheduled',
                message: 'Check back soon for the next weekly.',
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(contestsProvider.future),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final c = items[i];
                    Widget meta(IconData icon, String text) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 15, color: scheme.onSurfaceVariant),
                            const SizedBox(width: 5),
                            Text(text,
                                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                          ],
                        );
                    return StaggeredItem(
                      index: i,
                      animationKey: 'contest:${c.slug}',
                      child: TapScale(
                        onTap: () => context.push('/contest/${c.slug}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(c.title,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600, fontSize: 16)),
                                  ),
                                  StatusPill(c.status, color: AppColors.contestStatus(c.status)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 16,
                                runSpacing: 6,
                                children: [
                                  meta(Icons.list_alt_rounded, '${c.problemCount} problems'),
                                  meta(Icons.group_rounded, '${c.participantCount} joined'),
                                  meta(Icons.schedule_rounded, 'Starts ${c.startsAt.toLocal()}'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
