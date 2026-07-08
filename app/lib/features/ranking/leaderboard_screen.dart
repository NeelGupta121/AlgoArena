import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/staggered_item.dart';
import 'ranking_repository.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  Color _medal(int rank) => switch (rank) {
        1 => const Color(0xFFFFD700),
        2 => const Color(0xFFC0C0C0),
        3 => const Color(0xFFCD7F32),
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider);
    final mine = ref.watch(myRatingProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: Column(
        children: [
          mine.maybeWhen(
            data: (m) => Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.brand,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.military_tech_rounded, color: Colors.white, size: 40),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Your rating',
                            style: TextStyle(color: Colors.white70, fontSize: 13)),
                        Text('${m.rating}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  if (m.rank != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Rank', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        Text('#${m.rank}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                      ],
                    ),
                ],
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          Expanded(
            child: board.when(
              loading: () => const SkeletonList(),
              error: (e, _) => EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load leaderboard',
                message: '$e',
              ),
              data: (rows) => rows.isEmpty
                  ? const EmptyState(
                      icon: Icons.emoji_events_rounded,
                      title: 'No ranked players yet',
                      message: 'Solve a problem to claim the top spot!',
                    )
                  : RefreshIndicator(
                      onRefresh: () {
                        ref.invalidate(myRatingProvider);
                        return ref.refresh(leaderboardProvider.future);
                      },
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 4, bottom: 24),
                        itemCount: rows.length,
                        itemBuilder: (context, i) {
                          final r = rows[i];
                          final medal = _medal(r.rank);
                          final top3 = r.rank <= 3;
                          return StaggeredItem(
                            index: i,
                            animationKey: 'lb:${r.handle}',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                              child: Material(
                                color: scheme.surfaceContainerHighest.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: top3 ? medal : medal.withOpacity(0.15),
                                        child: Text('${r.rank}',
                                            style: TextStyle(
                                                color: top3 ? Colors.white : medal,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(r.name,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w600, fontSize: 15)),
                                            Text('@${r.handle}',
                                                style: TextStyle(
                                                    color: scheme.onSurfaceVariant,
                                                    fontSize: 12.5)),
                                          ],
                                        ),
                                      ),
                                      Text('${r.rating}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 17,
                                              color: AppColors.primary)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
