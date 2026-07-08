import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import 'review_repository.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  List<ReviewItem>? _items;
  Object? _error;
  int _i = 0;
  bool _grading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ref.read(reviewRepositoryProvider).queue();
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _grade(String problemId, int quality) async {
    setState(() => _grading = true);
    try {
      await ref.read(reviewRepositoryProvider).grade(problemId, quality);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _grading = false;
          _i += 1;
        });
      }
      ref.invalidate(reviewQueueProvider); // keep the Home banner in sync
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Review')), body: _body());
  }

  Widget _body() {
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load reviews',
        message: '$_error',
      );
    }
    final list = _items;
    if (list == null) return const Center(child: CircularProgressIndicator());
    if (list.isEmpty || _i >= list.length) {
      return const EmptyState(
        icon: Icons.check_circle_rounded,
        title: 'All caught up!',
        message: 'No problems are due for review right now.',
      );
    }

    final item = list[_i];
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text('${_i + 1} of ${list.length}', style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DifficultyChip(item.difficulty),
                    const SizedBox(height: 16),
                    Text(item.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/problem/${item.slug}'),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Open problem'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text('How well did you recall it?', style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          Row(
            children: [
              _gradeBtn('Again', 1, AppColors.hard, item.problemId),
              const SizedBox(width: 8),
              _gradeBtn('Hard', 3, AppColors.medium, item.problemId),
              const SizedBox(width: 8),
              _gradeBtn('Good', 4, AppColors.easy, item.problemId),
              const SizedBox(width: 8),
              _gradeBtn('Easy', 5, AppColors.primary, item.problemId),
            ],
          ),
        ],
      ),
    );
  }

  Widget _gradeBtn(String label, int quality, Color color, String problemId) => Expanded(
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 12)),
          onPressed: _grading ? null : () => _grade(problemId, quality),
          child: Text(label),
        ),
      );
}
