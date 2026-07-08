import 'package:flutter/material.dart';

import '../theme.dart';

/// A gradient hero header with a title, optional subtitle, and trailing actions.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 20,
        right: 8,
        top: MediaQuery.of(context).padding.top + 12,
        bottom: 22,
      ),
      decoration: const BoxDecoration(
        gradient: AppColors.brand,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.stadium_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text('AlgoArena',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: Colors.white)),
              const Spacer(),
              if (actions != null) ...actions!,
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: Colors.white, fontSize: 26),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 12),
              child: Text(subtitle!,
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ),
        ],
      ),
    );
  }
}
