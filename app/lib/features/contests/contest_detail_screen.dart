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

class ContestDetailScreen extends ConsumerStatefulWidget {
  const ContestDetailScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<ContestDetailScreen> createState() => _ContestDetailScreenState();
}

class _ContestDetailScreenState extends ConsumerState<ContestDetailScreen> {
  bool _joining = false;

  Future<void> _join(ContestDetail c) async {
    setState(() => _joining = true);
    try {
      await ref.read(contestsRepositoryProvider).join(c.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Joined! Submit within the window to score.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Join failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(contestDetailProvider(widget.slug));
    return Scaffold(
      appBar: AppBar(title: Text(async.valueOrNull?.title ?? 'Contest')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load contest',
          message: '$e',
        ),
        data: (c) => DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusPill(c.status, color: AppColors.contestStatus(c.status)),
                          const SizedBox(height: 6),
                          Text('Starts ${c.startsAt.toLocal()}',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _joining ? null : () => _join(c),
                      icon: _joining
                          ? const SizedBox(
                              width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.how_to_reg_rounded),
                      label: const Text('Join'),
                    ),
                  ],
                ),
              ),
              const TabBar(tabs: [Tab(text: 'Problems'), Tab(text: 'Standings')]),
              Expanded(child: TabBarView(children: [_problems(c), _standings()])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _problems(ContestDetail c) {
    if (c.problems.isEmpty) {
      return const EmptyState(
        icon: Icons.list_alt_rounded,
        title: 'No problems',
        message: 'This contest has no problems yet.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: c.problems.length,
      itemBuilder: (context, i) {
        final p = c.problems[i];
        return StaggeredItem(
          index: i,
          animationKey: 'cprob:${widget.slug}:${p.slug}',
          child: TapScale(
            onTap: () => context.push('/problem/${p.slug}'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primary.withOpacity(0.15),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text('${p.points} pts',
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  DifficultyChip(p.difficulty),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _standings() {
    final async = ref.watch(contestStandingsProvider(widget.slug));
    final scheme = Theme.of(context).colorScheme;
    return async.when(
      loading: () => const SkeletonList(),
      error: (e, _) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load standings',
        message: '$e',
      ),
      data: (rows) => rows.isEmpty
          ? const EmptyState(
              icon: Icons.leaderboard_rounded,
              title: 'No standings yet',
              message: 'Join and start solving to appear here.',
            )
          : RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(contestStandingsProvider(widget.slug).future),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: rows.length,
                itemBuilder: (context, i) {
                  final r = rows[i];
                  return StaggeredItem(
                    index: i,
                    animationKey: 'cstand:${widget.slug}:${r.handle}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      child: Material(
                        color: scheme.surfaceContainerHighest.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              CircleAvatar(radius: 18, child: Text('${r.rank}')),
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
                                            color: scheme.onSurfaceVariant, fontSize: 12.5)),
                                  ],
                                ),
                              ),
                              Text('${r.solved} solved · ${r.penalty} pen',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
