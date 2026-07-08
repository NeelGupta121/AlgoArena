import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_highlight/themes/monokai-sublime.dart';
import 'package:highlight/languages/python.dart';
import 'package:highlight/languages/javascript.dart';
import 'package:highlight/languages/java.dart';
import 'package:highlight/languages/cpp.dart';
import 'package:highlight/languages/go.dart';

import 'problem_detail.dart';
import 'draft_store.dart';
import 'drafts_repository.dart';
import '../../core/widgets/difficulty_chip.dart';
import 'widgets/code_toolbar.dart';
import '../submissions/submissions_repository.dart';

class ProblemDetailScreen extends ConsumerStatefulWidget {
  const ProblemDetailScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<ProblemDetailScreen> createState() => _ProblemDetailScreenState();
}

class _ProblemDetailScreenState extends ConsumerState<ProblemDetailScreen> {
  late CodeController _controller;
  EditorLang _lang = EditorLang.python;
  bool _initialized = false;
  bool _submitting = false;
  bool _running = false;
  Timer? _debounce;
  String? _problemId;

  @override
  void initState() {
    super.initState();
    _controller = CodeController(text: '', language: python);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  dynamic _modeFor(EditorLang l) {
    switch (l) {
      case EditorLang.python:
        return python;
      case EditorLang.javascript:
        return javascript;
      case EditorLang.java:
        return java;
      case EditorLang.cpp:
        return cpp;
      case EditorLang.go:
        return go;
    }
  }

  /// Load the starter template (or a saved draft) for [l] and switch highlighting.
  void _applyLanguage(ProblemDetail d, EditorLang l) {
    _lang = l;
    _problemId = d.id;
    final template = d.templates[l.apiValue] ?? '';
    _controller.dispose();
    _controller = CodeController(text: template, language: _modeFor(l));
    _controller.addListener(_onCodeChanged);
    _loadDraft(d, l);
  }

  /// Prefer a server draft (cross-device); fall back to a local draft; else template.
  Future<void> _loadDraft(ProblemDetail d, EditorLang l) async {
    String? saved;
    try {
      final server = await ref.read(draftsRepositoryProvider).get(d.id, l.apiValue);
      saved = server?.code;
    } catch (_) {/* offline — fall back to local */}
    saved ??= await ref.read(draftStoreProvider).read(widget.slug, l.apiValue);
    if (saved != null && saved.isNotEmpty && mounted && _lang == l) {
      _controller.removeListener(_onCodeChanged);
      _controller.text = saved;
      _controller.addListener(_onCodeChanged);
    }
  }

  // Debounced autosave to local storage AND the server (cross-device sync).
  void _onCodeChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      final code = _controller.text;
      ref.read(draftStoreProvider).save(widget.slug, _lang.apiValue, code);
      final pid = _problemId;
      if (pid != null) {
        ref.read(draftsRepositoryProvider).save(pid, _lang.apiValue, code).catchError((_) {});
      }
    });
  }

  Future<void> _submit(ProblemDetail d) async {
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final verdict = await ref.read(submissionsRepositoryProvider).submit(
            problemId: d.id,
            language: _lang.apiValue,
            sourceCode: _controller.text,
          );
      if (mounted) {
        _showVerdict(verdict);
        ref.invalidate(problemSubmissionsProvider(d.id));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Submission failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _runSamples(ProblemDetail d) async {
    FocusScope.of(context).unfocus();
    setState(() => _running = true);
    try {
      final result = await ref.read(submissionsRepositoryProvider).runSamples(
            problemId: d.id,
            language: _lang.apiValue,
            sourceCode: _controller.text,
          );
      if (mounted) _showRunResults(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Run failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _showRunResults(RunResult r) {
    final scheme = Theme.of(context).colorScheme;
    final color = r.accepted ? Colors.green : scheme.error;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Row(children: [
              Icon(r.accepted ? Icons.check_circle : Icons.error, color: color),
              const SizedBox(width: 8),
              Text('Samples: ${r.passedCount}/${r.totalCount} passed',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            for (final c in r.cases) _caseCard(c),
          ],
        ),
      ),
    );
  }

  Widget _caseCard(RunCase c) {
    final scheme = Theme.of(context).colorScheme;
    final ok = c.accepted;
    final statusColor = ok ? Colors.green : scheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(ok ? Icons.check_circle : Icons.cancel, size: 18, color: statusColor),
              const SizedBox(width: 6),
              Text('Case ${c.ordinal + 1} · ${c.status.replaceAll('_', ' ')}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: statusColor)),
              const Spacer(),
              if (c.runtimeMs != null)
                Text('${c.runtimeMs} ms', style: Theme.of(context).textTheme.labelSmall),
            ]),
            if (c.input != null) ...[
              const SizedBox(height: 8),
              Text('Input', style: Theme.of(context).textTheme.labelSmall),
              _mono(c.input!),
            ],
            if (c.expectedOutput != null) ...[
              const SizedBox(height: 8),
              Text('Expected', style: Theme.of(context).textTheme.labelSmall),
              _mono(c.expectedOutput!),
            ],
            if (c.actualOutput != null) ...[
              const SizedBox(height: 8),
              Text('Your output', style: Theme.of(context).textTheme.labelSmall),
              _mono(c.actualOutput!.trim().isEmpty ? '(no output)' : c.actualOutput!),
            ],
            if (c.message != null && c.message!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Details', style: Theme.of(context).textTheme.labelSmall),
              _mono(c.message!),
            ],
          ],
        ),
      ),
    );
  }

  void _showVerdict(Verdict v) {
    final scheme = Theme.of(context).colorScheme;
    final color = v.accepted ? Colors.green : scheme.error;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(v.accepted ? Icons.check_circle : Icons.cancel, color: color),
              const SizedBox(width: 8),
              Text(v.status.replaceAll('_', ' '),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: color, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            Text('Passed ${v.passedCount}/${v.totalCount} test cases'),
            if (v.runtimeMs != null) Text('Runtime: ${v.runtimeMs} ms'),
            if (v.memoryKb != null) Text('Memory: ${v.memoryKb} KB'),
            if (v.message != null && v.message!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Details:'),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: scheme.surfaceContainerHighest,
                child: SelectableText(v.message!,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(problemDetailProvider(widget.slug));
    final detail = async.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(detail?.title ?? 'Problem'),
        actions: [
          if (detail != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: DifficultyChip(detail.difficulty)),
            ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load problem.\n$e')),
        data: (d) {
          if (!_initialized) {
            _initialized = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _applyLanguage(d, _lang));
            });
          }
          return DefaultTabController(
            length: 3,
            child: Column(
              children: [
                const TabBar(tabs: [
                  Tab(text: 'Problem'),
                  Tab(text: 'Code'),
                  Tab(text: 'Runs'),
                ]),
                Expanded(
                  child: TabBarView(
                    children: [_problemTab(d), _codeTab(d), _submissionsTab(d)],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _problemTab(ProblemDetail d) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        MarkdownBody(data: d.statementMarkdown),
        if (d.constraints != null) ...[
          const SizedBox(height: 16),
          Text('Constraints', style: Theme.of(context).textTheme.titleMedium),
          MarkdownBody(data: d.constraints!),
        ],
        const SizedBox(height: 16),
        Text('Examples', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final s in d.samples)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Input', style: Theme.of(context).textTheme.labelSmall),
                  _mono(s.input),
                  const SizedBox(height: 8),
                  Text('Expected output', style: Theme.of(context).textTheme.labelSmall),
                  _mono(s.expected),
                ],
              ),
            ),
          ),
        if (d.leetcodeUrl != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Copy equivalent LeetCode link'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: d.leetcodeUrl!));
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('LeetCode link copied')));
              },
            ),
          ),
      ],
    );
  }

  Widget _mono(String s) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6),
        ),
        child: SelectableText(s, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      );

  Widget _submissionsTab(ProblemDetail d) {
    final async = ref.watch(problemSubmissionsProvider(d.id));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Failed to load submissions.\n$e')),
      data: (items) => items.isEmpty
          ? const Center(child: Text('No submissions yet — hit Submit to build history.'))
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final s = items[i];
                final color =
                    s.accepted ? Colors.green : Theme.of(context).colorScheme.error;
                return ListTile(
                  leading: Icon(s.accepted ? Icons.check_circle : Icons.cancel, color: color),
                  title: Text(s.status.replaceAll('_', ' '),
                      style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${s.language} · ${s.passedCount}/${s.totalCount} passed'
                    '${s.runtimeMs != null ? ' · ${s.runtimeMs} ms' : ''}',
                  ),
                  trailing:
                      Text(_ago(s.createdAt), style: Theme.of(context).textTheme.labelSmall),
                );
              },
            ),
    );
  }

  String _ago(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  Widget _codeTab(ProblemDetail d) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              DropdownButton<EditorLang>(
                value: _lang,
                underline: const SizedBox.shrink(),
                items: [
                  for (final l in EditorLang.values)
                    DropdownMenuItem(value: l, child: Text(l.label)),
                ],
                onChanged: (l) {
                  if (l != null) setState(() => _applyLanguage(d, l));
                },
              ),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('Reset'),
                onPressed: () async {
                  await ref.read(draftStoreProvider).clear(widget.slug, _lang.apiValue);
                  try {
                    await ref.read(draftsRepositoryProvider).save(d.id, _lang.apiValue, '');
                  } catch (_) {}
                  if (mounted) setState(() => _applyLanguage(d, _lang));
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: CodeTheme(
            data: CodeThemeData(styles: monokaiSublimeTheme),
            child: CodeField(
              controller: _controller,
              expands: true,
              wrap: false, // horizontal scroll for long lines
              textStyle: const TextStyle(fontFamily: 'monospace', fontSize: 14),
              gutterStyle: const GutterStyle(showFoldingHandles: false, showErrors: false),
            ),
          ),
        ),
        CodeToolbar(controller: _controller),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (_running || _submitting) ? null : () => _runSamples(d),
                    icon: _running
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.play_circle_outline),
                    label: Text(_running ? 'Running…' : 'Run samples'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (_submitting || _running) ? null : () => _submit(d),
                    icon: _submitting
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.cloud_upload_outlined),
                    label: Text(_submitting ? 'Judging…' : 'Submit'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
