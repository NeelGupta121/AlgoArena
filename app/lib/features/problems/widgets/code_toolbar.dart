import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';

/// A horizontally-scrolling row of coding symbols shown above the keyboard.
/// This is the key to making code entry bearable on a phone: the symbols hardest
/// to reach on a mobile keyboard ({}, [], (), <>, ;, =, etc.) are one tap away,
/// and bracket pairs auto-place the caret inside.
class CodeToolbar extends StatelessWidget {
  const CodeToolbar({super.key, required this.controller});

  final CodeController controller;

  // label, text-to-insert, how many chars to move the caret back (for pairs).
  static const List<(String, String, int)> _keys = [
    ('Tab', '  ', 0),
    ('()', '()', 1),
    ('{}', '{}', 1),
    ('[]', '[]', 1),
    ('<>', '<>', 1),
    ('""', '""', 1),
    ("''", "''", 1),
    (';', ';', 0),
    (':', ':', 0),
    ('=', '=', 0),
    ('+', '+', 0),
    ('-', '-', 0),
    ('*', '*', 0),
    ('/', '/', 0),
    ('%', '%', 0),
    ('&', '&', 0),
    ('|', '|', 0),
    ('!', '!', 0),
    ('.', '.', 0),
    ('_', '_', 0),
  ];

  void _insert(String text, int caretBack) {
    final value = controller.value;
    final full = value.text;
    var start = value.selection.start;
    var end = value.selection.end;
    if (start < 0 || end < 0) {
      start = full.length;
      end = full.length;
    }
    final newText = full.replaceRange(start, end, text);
    final offset = (start + text.length - caretBack).clamp(0, newText.length);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      child: SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          itemCount: _keys.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (context, i) {
            final (label, text, caretBack) = _keys[i];
            return InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _insert(text, caretBack),
              child: Container(
                alignment: Alignment.center,
                constraints: const BoxConstraints(minWidth: 42),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Text(label,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 15)),
              ),
            );
          },
        ),
      ),
    );
  }
}
