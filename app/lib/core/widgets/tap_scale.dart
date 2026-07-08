import 'package:flutter/material.dart';

/// A rounded, tappable surface that scales down slightly on press (with ripple).
class TapScale extends StatefulWidget {
  const TapScale({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 20,
    this.color,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  final Widget child;
  final VoidCallback onTap;
  final double borderRadius;
  final Color? color;
  final EdgeInsets margin;

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    return Padding(
      padding: widget.margin,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: widget.color ??
              Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onTap,
            onHighlightChanged: (pressed) => setState(() => _scale = pressed ? 0.97 : 1.0),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
