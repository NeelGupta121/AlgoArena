import 'package:flutter/material.dart';

/// Fades + slides an item in, delayed by its list index. When [animationKey] has
/// already animated once this session, the item renders instantly (no replay on
/// scroll/recycle or tab switches).
class StaggeredItem extends StatefulWidget {
  const StaggeredItem({
    super.key,
    required this.index,
    required this.child,
    this.animationKey,
    this.step = const Duration(milliseconds: 55),
    this.maxSteps = 12,
  });

  final int index;
  final Widget child;
  final Object? animationKey;
  final Duration step;
  final int maxSteps;

  @override
  State<StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<StaggeredItem>
    with SingleTickerProviderStateMixin {
  static final Set<Object> _seen = <Object>{};

  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(_fade);

  @override
  void initState() {
    super.initState();
    final key = widget.animationKey;
    if (key != null && _seen.contains(key)) {
      _c.value = 1.0; // already revealed once — show instantly
      return;
    }
    if (key != null) _seen.add(key);
    final steps = widget.index.clamp(0, widget.maxSteps);
    Future.delayed(widget.step * steps, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
