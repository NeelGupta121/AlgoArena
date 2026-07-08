import 'package:flutter/material.dart';

import '../theme.dart';

/// A soft, rounded difficulty pill (Easy / Medium / Hard).
class DifficultyChip extends StatelessWidget {
  const DifficultyChip(this.difficulty, {super.key, this.small = false});

  final String difficulty;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.difficulty(difficulty);
    final label = difficulty.isEmpty
        ? difficulty
        : difficulty[0] + difficulty.substring(1).toLowerCase();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 8 : 11, vertical: small ? 3 : 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: small ? 11 : 12.5,
        ),
      ),
    );
  }
}

/// A generic status pill (contest status, etc.).
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11.5),
      ),
    );
  }
}
