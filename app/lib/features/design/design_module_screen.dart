import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import 'design_repository.dart';
import 'design_screen.dart' show designTypeLabel, designTypeColor;

// Fixed answer sections (id, label, hint) — shared across all design modules.
const List<(String, String, String)> _sections = [
  ('requirements', 'Requirements', 'Functional + non-functional. Scale, latency, consistency.'),
  ('api', 'API', 'Key endpoints / methods and their shapes.'),
  ('dataModel', 'Data Model', 'Entities, keys, indexes.'),
  ('architecture', 'Architecture', 'Components and how a request flows through them.'),
  ('scaling', 'Scaling & Bottlenecks', 'Where it breaks; sharding / caching strategy.'),
  ('tradeoffs', 'Tradeoffs', 'Key decisions and what you gave up.'),
];

// Self-assessment rubric (stored under answerJson['rubric'] as { c0: bool, ... }).
const List<String> _rubric = [
  'Clarified functional + non-functional requirements',
  'Estimated scale / capacity',
  'Defined a clear API',
  'Specified a data model with keys',
  'Described the high-level architecture',
  'Identified bottlenecks + a scaling strategy',
  'Discussed at least one explicit tradeoff',
];

class DesignModuleScreen extends ConsumerStatefulWidget {
  const DesignModuleScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<DesignModuleScreen> createState() => _DesignModuleScreenState();
}

class _DesignModuleScreenState extends ConsumerState<DesignModuleScreen> {
  final Map<String, TextEditingController> _controllers = {
    for (final s in _sections) s.$1: TextEditingController(),
  };
  final List<bool> _checks = List<bool>.filled(_rubric.length, false);
  bool _initialized = false;
  bool _submitting = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get _score => (_checks.where((c) => c).length / _rubric.length * 100).round();

  /// One-time prefill from the latest submission (guarded; no setState needed —
  /// runs inside the build that already has this data).
  void _prefillOnce(DesignDetail d) {
    if (_initialized) return;
    _initialized = true;
    final answer = d.latestSubmission?.answerJson;
    if (answer == null) return;
    for (final s in _sections) {
      _controllers[s.$1]!.text = (answer[s.$1] as String?) ?? '';
    }
    final rubric = (answer['rubric'] as Map?)?.cast<String, dynamic>();
    if (rubric != null) {
      for (var i = 0; i < _rubric.length; i++) {
        _checks[i] = rubric['c$i'] == true;
      }
    }
  }

  Future<void> _submit(DesignDetail d) async {
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final answerJson = <String, dynamic>{
      for (final s in _sections) s.$1: _controllers[s.$1]!.text.trim(),
      'rubric': {for (var i = 0; i < _rubric.length; i++) 'c$i': _checks[i]},
    };
    try {
      await ref
          .read(designRepositoryProvider)
          .submit(d.slug, answerJson: answerJson, rubricScore: _score);
      ref.invalidate(designDetailProvider(d.slug));
      ref.invalidate(designListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submitted — self-score $_score%')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(designDetailProvider(widget.slug));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(async.valueOrNull?.title ?? 'Design')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load module',
          message: '$e',
        ),
        data: (d) {
          _prefillOnce(d);
          final color = designTypeColor(d.type);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Row(children: [StatusPill(designTypeLabel(d.type), color: color)]),
              const SizedBox(height: 12),

              // Collapsible briefing.
              Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  initiallyExpanded: d.latestSubmission == null,
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Briefing',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [MarkdownBody(data: d.contentMarkdown)],
                ),
              ),
              const SizedBox(height: 20),

              Text('Your design', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Answer each section in your own words.',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 12),

              for (final s in _sections) _sectionField(s),

              const SizedBox(height: 8),
              Text('Self-assessment', style: Theme.of(context).textTheme.titleLarge),
              Text('Tick what your answer covers — this sets your score.',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 4),
              for (var i = 0; i < _rubric.length; i++)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _checks[i],
                  onChanged: (v) => setState(() => _checks[i] = v ?? false),
                  title: Text(_rubric[i], style: const TextStyle(fontSize: 14)),
                ),

              const SizedBox(height: 12),
              _scoreBar(scheme, color),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : () => _submit(d),
                  icon: _submitting
                      ? const SizedBox(
                          width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send_rounded),
                  label: Text(_submitting ? 'Submitting…' : 'Submit (self-score $_score%)'),
                ),
              ),
              if (d.latestSubmission != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Last submitted: ${d.latestSubmission!.rubricScore ?? 0}%'
                    '${d.latestSubmission!.createdAt != null ? ' · ${d.latestSubmission!.createdAt!.toLocal().toString().split('.').first}' : ''}',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionField((String, String, String) s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
          const SizedBox(height: 6),
          TextField(
            controller: _controllers[s.$1],
            minLines: 3,
            maxLines: 8,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              hintText: s.$3,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreBar(ColorScheme scheme, Color color) {
    final pct = _score / 100.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Coverage', style: TextStyle(fontWeight: FontWeight.w600)),
            Text('$_score%', style: TextStyle(fontWeight: FontWeight.w700, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: scheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
