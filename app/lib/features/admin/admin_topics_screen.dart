import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/tap_scale.dart';
import '../lessons/lessons_repository.dart';
import 'admin_repository.dart';

class AdminTopicsScreen extends ConsumerWidget {
  const AdminTopicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminTopicsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Topics')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref, null),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New topic'),
      ),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load topics',
          message: adminErrorMessage(e),
        ),
        data: (topics) {
          if (topics.isEmpty) {
            return const EmptyState(
              icon: Icons.category_rounded,
              title: 'No topics yet',
              message: 'Create a topic to group lessons and problems.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(adminTopicsProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [
                for (final t in topics)
                  TapScale(
                    onTap: () => _openEditor(context, ref, t),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600, fontSize: 15)),
                                const SizedBox(height: 4),
                                Text(
                                  '${t.slug}  ·  ${t.lessonCount} lesson${t.lessonCount == 1 ? '' : 's'} · ${t.problemCount} problem${t.problemCount == 1 ? '' : 's'}',
                                  style: TextStyle(
                                      color: scheme.onSurfaceVariant, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline_rounded),
                            color: AppColors.hard,
                            onPressed: () => _confirmDelete(context, ref, t),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, WidgetRef ref, AdminTopic? topic) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TopicEditorDialog(topic: topic),
    );
    if (saved == true) {
      ref.invalidate(adminTopicsProvider);
      ref.invalidate(lessonsProvider); // Learn tab reflects new/renamed topics
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AdminTopic t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete “${t.name}”?'),
        content: Text(
          t.lessonCount > 0 || t.problemCount > 0
              ? 'This topic still has ${t.lessonCount} lesson(s) and ${t.problemCount} problem(s). '
                  'The server will refuse until they are reassigned or removed.'
              : 'This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.hard),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteTopic(t.id);
      ref.invalidate(adminTopicsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Deleted “${t.name}”')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(adminErrorMessage(e))));
      }
    }
  }
}

class TopicEditorDialog extends ConsumerStatefulWidget {
  const TopicEditorDialog({super.key, this.topic});
  final AdminTopic? topic;

  @override
  ConsumerState<TopicEditorDialog> createState() => _TopicEditorDialogState();
}

class _TopicEditorDialogState extends ConsumerState<TopicEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _slug;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _order;
  bool _saving = false;

  bool get _isEdit => widget.topic != null;

  @override
  void initState() {
    super.initState();
    final t = widget.topic;
    _slug = TextEditingController(text: t?.slug ?? '');
    _name = TextEditingController(text: t?.name ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _order = TextEditingController(text: '${t?.order ?? 0}');
  }

  @override
  void dispose() {
    _slug.dispose();
    _name.dispose();
    _description.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'slug': _slug.text.trim(),
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'order': int.tryParse(_order.text.trim()) ?? 0,
    };
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (_isEdit) {
        await repo.updateTopic(widget.topic!.id, body);
      } else {
        await repo.createTopic(body);
      }
      if (mounted) Navigator.pop(context, true);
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
    return AlertDialog(
      title: Text(_isEdit ? 'Edit topic' : 'New topic'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _slug,
                decoration: const InputDecoration(
                    labelText: 'Slug', hintText: 'e.g. dynamic-programming'),
                validator: slugValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Description (optional)'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _order,
                decoration: const InputDecoration(labelText: 'Order'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}
