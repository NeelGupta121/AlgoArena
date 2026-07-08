import 'package:flutter/material.dart';

/// A pulsing skeleton placeholder list that mirrors the card layout while loading.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 6});
  final int count;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final color = scheme.onSurface.withOpacity(0.06 + 0.06 * _c.value);
        Widget bar(double w, double h) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
            );
        return ListView.builder(
          padding: const EdgeInsets.only(top: 20, bottom: 24),
          itemCount: widget.count,
          itemBuilder: (context, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withOpacity(0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(double.infinity, 13),
                        const SizedBox(height: 8),
                        bar(120, 11),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  bar(52, 22),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
