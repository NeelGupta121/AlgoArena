import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/empty_state.dart';
import 'admin_repository.dart';

const _difficulties = ['EASY', 'MEDIUM', 'HARD'];
const _languages = ['PYTHON', 'JAVA', 'CPP', 'JAVASCRIPT', 'GO'];

/// Mutable editor row for a test case (owns its controllers).
class _TcRow {
  _TcRow({String input = '', String expected = '', this.isSample = false})
      : input = TextEditingController(text: input),
        expected = TextEditingController(text: expected);
  final TextEditingController input;
  final TextEditingController expected;
  bool isSample;
  void dispose() {
    input.dispose();
    expected.dispose();
  }
}

/// Mutable editor row for a code template.
class _TplRow {
  _TplRow({this.language = 'PYTHON', String template = ''})
      : template = TextEditingController(text: template);
  String language;
  final TextEditingController template;
  void dispose() => template.dispose();
}

/// Create (id == null) or edit a problem, including its test cases + templates.
class AdminProblemEditorScreen extends ConsumerStatefulWidget {
  const AdminProblemEditorScreen({super.key, this.id});
  final String? id;

  @override
  ConsumerState<AdminProblemEditorScreen> createState() =>
      _AdminProblemEditorScreenState();
}

class _AdminProblemEditorScreenState extends ConsumerState<AdminProblemEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _slug = TextEditingController();
  final _title = TextEditingController();
  final _statement = TextEditingController();
  final _constraints = TextEditingController();
  final _tags = TextEditingController();
  final _timeLimit = TextEditingController(text: '2000');
  final _memoryLimit = TextEditingController(text: '262144');
  String _difficulty = 'EASY';
  String? _topicSlug;
  bool _isPublished = false;

  final List<_TcRow> _testCases = [];
  final List<_TplRow> _templates = [];

  bool _loading = false;
  bool _saving = false;
  String? _loadError;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _fetch();
    } else {
      // Start with one sample test case for convenience.
      _testCases.add(_TcRow(isSample: true));
    }
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final p = await ref.read(adminRepositoryProvider).getProblem(widget.id!);
      _slug.text = p.slug;
      _title.text = p.title;
      _statement.text = p.statementMarkdown;
      _constraints.text = p.constraints ?? '';
      _tags.text = p.tags.join(', ');
      _timeLimit.text = '${p.timeLimitMs}';
      _memoryLimit.text = '${p.memoryLimitKb}';
      _difficulty = _difficulties.contains(p.difficulty) ? p.difficulty : 'EASY';
      _topicSlug = p.topicSlug;
      _isPublished = p.isPublished;
      for (final t in p.testCases) {
        _testCases.add(_TcRow(
            input: t.input, expected: t.expectedOutput, isSample: t.isSample));
      }
      if (_testCases.isEmpty) _testCases.add(_TcRow(isSample: true));
      for (final c in p.codeTemplates) {
        _templates.add(_TplRow(language: c.language, template: c.template));
      }
    } catch (e) {
      _loadError = adminErrorMessage(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _slug.dispose();
    _title.dispose();
    _statement.dispose();
    _constraints.dispose();
    _tags.dispose();
    _timeLimit.dispose();
    _memoryLimit.dispose();
    for (final t in _testCases) {
      t.dispose();
    }
    for (final t in _templates) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_testCases.isEmpty) {
      _snack('Add at least one test case');
      return;
    }
    if (_testCases.any((t) => t.expected.text.trim().isEmpty)) {
      _snack('Every test case needs an expected output');
      return;
    }
    setState(() => _saving = true);

    final tags = _tags.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final body = <String, dynamic>{
      'slug': _slug.text.trim(),
      'title': _title.text.trim(),
      'difficulty': _difficulty,
      'topicSlug': _topicSlug ?? '', // '' clears / leaves uncategorized
      'statementMarkdown': _statement.text,
      'constraints': _constraints.text.trim(),
      'timeLimitMs': int.tryParse(_timeLimit.text.trim()) ?? 2000,
      'memoryLimitKb': int.tryParse(_memoryLimit.text.trim()) ?? 262144,
      'isPublished': _isPublished,
      'tags': tags,
      'testCases': [
        for (final t in _testCases)
          {
            'input': t.input.text,
            'expectedOutput': t.expected.text,
            'isSample': t.isSample,
          },
      ],
      'codeTemplates': [
        for (final t in _templates)
          if (t.template.text.trim().isNotEmpty)
            {'language': t.language, 'template': t.template.text},
      ],
    };

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (_isEdit) {
        await repo.updateProblem(widget.id!, body);
      } else {
        await repo.createProblem(body);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _saving = false);
      _snack(adminErrorMessage(e));
    }
  }

  void _snack(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicsAsync = ref.watch(adminTopicsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit problem' : 'New problem')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load problem',
                  message: _loadError)
              : topicsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not load topics',
                      message: adminErrorMessage(e)),
                  data: (topics) => Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      children: [
                        TextFormField(
                          controller: _slug,
                          decoration: const InputDecoration(
                              labelText: 'Slug', hintText: 'e.g. two-sum'),
                          validator: slugValidator,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _title,
                          decoration: const InputDecoration(labelText: 'Title'),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _difficulty,
                                decoration:
                                    const InputDecoration(labelText: 'Difficulty'),
                                items: [
                                  for (final d in _difficulties)
                                    DropdownMenuItem(value: d, child: Text(d)),
                                ],
                                onChanged: (v) =>
                                    setState(() => _difficulty = v ?? 'EASY'),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: DropdownButtonFormField<String?>(
                                value: topics.any((t) => t.slug == _topicSlug)
                                    ? _topicSlug
                                    : null,
                                decoration: const InputDecoration(labelText: 'Topic'),
                                items: [
                                  const DropdownMenuItem(
                                      value: null, child: Text('No topic')),
                                  for (final t in topics)
                                    DropdownMenuItem(value: t.slug, child: Text(t.name)),
                                ],
                                onChanged: (v) => setState(() => _topicSlug = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _tags,
                          decoration: const InputDecoration(
                            labelText: 'Tags (comma-separated)',
                            hintText: 'array, hash-map',
                          ),
                        ),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Published'),
                          subtitle: Text(_isPublished
                              ? 'Visible in Practice'
                              : 'Draft — hidden from learners'),
                          value: _isPublished,
                          onChanged: (v) => setState(() => _isPublished = v),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _statement,
                          decoration: const InputDecoration(
                            labelText: 'Statement (Markdown)',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          minLines: 6,
                          maxLines: null,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _constraints,
                          decoration: const InputDecoration(
                            labelText: 'Constraints (optional)',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          minLines: 2,
                          maxLines: null,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _timeLimit,
                                decoration:
                                    const InputDecoration(labelText: 'Time limit (ms)'),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextFormField(
                                controller: _memoryLimit,
                                decoration:
                                    const InputDecoration(labelText: 'Memory (KB)'),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        _sectionHeader(context, 'Test cases',
                            'Sample cases are shown on Run; the rest are hidden (Submit).'),
                        for (var i = 0; i < _testCases.length; i++)
                          _testCaseCard(context, i),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _testCases.add(_TcRow())),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add test case'),
                        ),
                        const SizedBox(height: 22),
                        _sectionHeader(context, 'Starter templates (optional)',
                            'Per-language boilerplate shown in the code editor.'),
                        for (var i = 0; i < _templates.length; i++)
                          _templateCard(context, i),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _templates.add(_TplRow())),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add template'),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.save_rounded),
                          label: Text(_saving
                              ? 'Saving…'
                              : _isEdit
                                  ? 'Save changes'
                                  : 'Create problem'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, String subtitle) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          Text(subtitle,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _testCaseCard(BuildContext context, int i) {
    final scheme = Theme.of(context).colorScheme;
    final tc = _testCases[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withOpacity(0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Case ${i + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const Spacer(),
              IconButton(
                tooltip: 'Remove',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() {
                  _testCases.removeAt(i).dispose();
                }),
              ),
            ],
          ),
          TextField(
            controller: tc.input,
            decoration: const InputDecoration(labelText: 'Input (stdin)'),
            minLines: 1,
            maxLines: 4,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: tc.expected,
            decoration: const InputDecoration(labelText: 'Expected output (stdout)'),
            minLines: 1,
            maxLines: 4,
          ),
          Row(
            children: [
              Checkbox(
                value: tc.isSample,
                onChanged: (v) => setState(() => tc.isSample = v ?? false),
              ),
              const Text('Sample (visible to users)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _templateCard(BuildContext context, int i) {
    final scheme = Theme.of(context).colorScheme;
    final tpl = _templates[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withOpacity(0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DropdownButton<String>(
                value: tpl.language,
                items: [
                  for (final l in _languages)
                    DropdownMenuItem(value: l, child: Text(l)),
                ],
                onChanged: (v) => setState(() => tpl.language = v ?? 'PYTHON'),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() {
                  _templates.removeAt(i).dispose();
                }),
              ),
            ],
          ),
          TextField(
            controller: tpl.template,
            decoration: const InputDecoration(
              labelText: 'Template code',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
            minLines: 3,
            maxLines: null,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
        ],
      ),
    );
  }
}
