import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';

enum GrandmaState { calm, happy, angry, superAngry }

class GrandmaCharacterWidget extends StatefulWidget {
  const GrandmaCharacterWidget({
    super.key,
    required this.state,
    this.height = 260,
    this.showBadge = false,
    this.badgeText,
  });

  final GrandmaState state;
  final double height;
  final bool showBadge;
  final String? badgeText;

  @override
  State<GrandmaCharacterWidget> createState() => _GrandmaCharacterWidgetState();
}

class _GrandmaCharacterWidgetState extends State<GrandmaCharacterWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.state == GrandmaState.superAngry) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant GrandmaCharacterWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == GrandmaState.superAngry &&
        oldWidget.state != GrandmaState.superAngry) {
      _controller.repeat(reverse: true);
    } else if (widget.state != GrandmaState.superAngry) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _assetPath {
    return switch (widget.state) {
      GrandmaState.calm => 'assets/reference/calm.png',
      GrandmaState.happy => 'assets/reference/happy.png',
      GrandmaState.angry => 'assets/reference/angry.png',
      GrandmaState.superAngry => 'assets/reference/super_angry.png',
    };
  }

  Color get _baseTint {
    return switch (widget.state) {
      GrandmaState.calm => AppColors.primary.withValues(alpha: 0.10),
      GrandmaState.happy => AppColors.success.withValues(alpha: 0.10),
      GrandmaState.angry => AppColors.angry.withValues(alpha: 0.15),
      GrandmaState.superAngry => AppColors.superAngry.withValues(alpha: 0.20),
    };
  }

  String get _label {
    return switch (widget.state) {
      GrandmaState.calm => 'CALM',
      GrandmaState.happy => 'HAPPY',
      GrandmaState.angry => 'ANGRY',
      GrandmaState.superAngry => 'SUPER ANGRY',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showBadge)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: switch (widget.state) {
                GrandmaState.calm => AppColors.primary,
                GrandmaState.happy => AppColors.success,
                GrandmaState.angry => AppColors.angry,
                GrandmaState.superAngry => AppColors.superAngry,
              },
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.badgeText ?? _label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
        SizedBox(
          height: widget.height,
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              final pulseValue = _pulseAnimation.value;
              final tintAlpha = widget.state == GrandmaState.superAngry
                  ? 0.20 + (pulseValue * 0.40) // Pulses up to 0.60 alpha
                  : _baseTint.a;
                  
              final colorFilter = ColorFilter.mode(
                widget.state == GrandmaState.superAngry
                    ? AppColors.superAngry.withValues(alpha: tintAlpha)
                    : _baseTint,
                BlendMode.screen,
              );

              return Container(
                decoration: widget.state == GrandmaState.superAngry
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.superAngry.withValues(alpha: pulseValue * 0.4),
                            blurRadius: 40 * pulseValue,
                            spreadRadius: 10 * pulseValue,
                          ),
                        ],
                      )
                    : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ColorFiltered(
                    colorFilter: colorFilter,
                    child: child,
                  ),
                ),
              );
            },
            child: Image.asset(_assetPath, fit: BoxFit.contain),
          ),
        ),
      ],
    );
  }
}
