import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/empty_state.dart';
import 'admin_repository.dart';

/// Create (id == null) or edit an existing lesson.
class AdminLessonEditorScreen extends ConsumerStatefulWidget {
  const AdminLessonEditorScreen({super.key, this.id});
  final String? id;

  @override
  ConsumerState<AdminLessonEditorScreen> createState() => _AdminLessonEditorScreenState();
}

class _AdminLessonEditorScreenState extends ConsumerState<AdminLessonEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _slug = TextEditingController();
  final _title = TextEditingController();
  final _order = TextEditingController(text: '0');
  final _estMinutes = TextEditingController(text: '10');
  final _content = TextEditingController();
  String? _topicSlug;

  bool _loading = false;
  bool _saving = false;
  String? _loadError;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final l = await ref.read(adminRepositoryProvider).getLesson(widget.id!);
      _slug.text = l.slug;
      _title.text = l.title;
      _order.text = '${l.order}';
      _estMinutes.text = '${l.estMinutes}';
      _content.text = l.contentMarkdown;
      _topicSlug = l.topicSlug;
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
    _order.dispose();
    _estMinutes.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_topicSlug == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pick a topic')));
      return;
    }
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'topicSlug': _topicSlug,
      'slug': _slug.text.trim(),
      'title': _title.text.trim(),
      'contentMarkdown': _content.text,
      'order': int.tryParse(_order.text.trim()) ?? 0,
      'estMinutes': int.tryParse(_estMinutes.text.trim()) ?? 10,
    };
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (_isEdit) {
        await repo.updateLesson(widget.id!, body);
      } else {
        await repo.createLesson(body);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(adminErrorMessage(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicsAsync = ref.watch(adminTopicsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit lesson' : 'New lesson')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load lesson',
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
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      children: [
                        DropdownButtonFormField<String>(
                          value: topics.any((t) => t.slug == _topicSlug) ? _topicSlug : null,
                          decoration: const InputDecoration(labelText: 'Topic'),
                          items: [
                            for (final t in topics)
                              DropdownMenuItem(value: t.slug, child: Text(t.name)),
                          ],
                          onChanged: (v) => setState(() => _topicSlug = v),
                          validator: (v) => v == null ? 'Pick a topic' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _slug,
                          decoration: const InputDecoration(
                              labelText: 'Slug', hintText: 'e.g. two-pointers'),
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
                              child: TextFormField(
                                controller: _estMinutes,
                                decoration: const InputDecoration(labelText: 'Est. minutes'),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextFormField(
                                controller: _order,
                                decoration: const InputDecoration(labelText: 'Order'),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _content,
                          decoration: const InputDecoration(
                            labelText: 'Content (Markdown)',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          minLines: 10,
                          maxLines: null,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 20),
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
                                  : 'Create lesson'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
