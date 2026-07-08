import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/tap_scale.dart';
import 'lessons_repository.dart';

class LessonReaderScreen extends ConsumerStatefulWidget {
  const LessonReaderScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<LessonReaderScreen> createState() => _LessonReaderScreenState();
}

class _LessonReaderScreenState extends ConsumerState<LessonReaderScreen> {
  bool _completing = false;

  Future<void> _complete() async {
    setState(() => _completing = true);
    try {
      await ref.read(lessonsRepositoryProvider).complete(widget.slug);
      ref.invalidate(lessonDetailProvider(widget.slug));
      ref.invalidate(lessonsProvider); // refresh the Learn list's checkmarks
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Lesson marked complete ✓')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(lessonDetailProvider(widget.slug));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(async.valueOrNull?.title ?? 'Lesson')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load lesson',
          message: '$e',
        ),
        data: (l) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              children: [
                Icon(Icons.menu_book_rounded, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text('${l.topicName} · ${l.estMinutes} min read',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 12),
            MarkdownBody(data: l.contentMarkdown),
            if (l.relatedProblems.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Practice', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 2),
              Text('Problems from this topic to apply what you learned.',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 8),
              for (final p in l.relatedProblems) _RelatedProblemRow(problem: p),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: l.completed
                  ? OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.check_circle_rounded, color: AppColors.easy),
                      label: const Text('Completed'),
                    )
                  : FilledButton.icon(
                      onPressed: _completing ? null : _complete,
                      icon: _completing
                          ? const SizedBox(
                              width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.check_rounded),
                      label: Text(_completing ? 'Saving…' : 'Mark complete'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RelatedProblemRow extends StatelessWidget {
  const _RelatedProblemRow({required this.problem});
  final RelatedProblem problem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.difficulty(problem.difficulty);
    return TapScale(
      onTap: () => context.push('/problem/${problem.slug}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.code_rounded, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(problem.title,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
            ),
            const SizedBox(width: 8),
            DifficultyChip(problem.difficulty, small: true),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}
