import 'dart:math' as math;

import 'package:flutter/material.dart';

class ShakeEffect extends StatefulWidget {
  const ShakeEffect({
    super.key,
    required this.child,
    this.enabled = true,
    this.amplitude = 6,
  });

  final Widget child;
  final bool enabled;
  final double amplitude;

  @override
  State<ShakeEffect> createState() => _ShakeEffectState();
}

class _ShakeEffectState extends State<ShakeEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void didUpdateWidget(covariant ShakeEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.enabled && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value * 2 * math.pi;
        final dx = math.sin(t * 2) * widget.amplitude;
        return Transform.translate(offset: Offset(dx * 0.18, 0), child: child);
      },
    );
  }
}
