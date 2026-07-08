import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/empty_state.dart';
import '../design/design_screen.dart' show designTypeLabel;
import 'admin_repository.dart';

const _designTypes = ['HLD', 'LLD', 'SYSTEM_DESIGN'];

/// Create (id == null) or edit a design module.
class AdminDesignEditorScreen extends ConsumerStatefulWidget {
  const AdminDesignEditorScreen({super.key, this.id});
  final String? id;

  @override
  ConsumerState<AdminDesignEditorScreen> createState() => _AdminDesignEditorScreenState();
}

class _AdminDesignEditorScreenState extends ConsumerState<AdminDesignEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _slug = TextEditingController();
  final _title = TextEditingController();
  final _order = TextEditingController(text: '0');
  final _content = TextEditingController();
  String _type = 'HLD';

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
      final m = await ref.read(adminRepositoryProvider).getDesign(widget.id!);
      _slug.text = m.slug;
      _title.text = m.title;
      _order.text = '${m.order}';
      _content.text = m.contentMarkdown;
      _type = _designTypes.contains(m.type) ? m.type : 'HLD';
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
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'slug': _slug.text.trim(),
      'title': _title.text.trim(),
      'type': _type,
      'contentMarkdown': _content.text,
      'order': int.tryParse(_order.text.trim()) ?? 0,
    };
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (_isEdit) {
        await repo.updateDesign(widget.id!, body);
      } else {
        await repo.createDesign(body);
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
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit design module' : 'New design module')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load module',
                  message: _loadError)
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    children: [
                      DropdownButtonFormField<String>(
                        value: _type,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: [
                          for (final t in _designTypes)
                            DropdownMenuItem(value: t, child: Text(designTypeLabel(t))),
                        ],
                        onChanged: (v) => setState(() => _type = v ?? 'HLD'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _slug,
                        decoration: const InputDecoration(
                            labelText: 'Slug', hintText: 'e.g. hld-rate-limiter'),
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
                      TextFormField(
                        controller: _order,
                        decoration: const InputDecoration(labelText: 'Order'),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _content,
                        decoration: const InputDecoration(
                          labelText: 'Briefing (Markdown)',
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
                                : 'Create module'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
