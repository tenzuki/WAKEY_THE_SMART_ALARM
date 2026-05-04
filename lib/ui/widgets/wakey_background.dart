import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';

class WakeyBackground extends StatelessWidget {
  const WakeyBackground({
    super.key,
    this.topGlow,
    this.bottomGlow,
    this.gradient,
    this.backgroundAlignment = const Alignment(0, -0.5),
    this.backgroundOpacity = 0.2,
    this.backgroundScale = 1.0,
    this.showBackgroundImage = true,
  });

  final Color? topGlow;
  final Color? bottomGlow;
  final List<Color>? gradient;
  final Alignment backgroundAlignment;
  final double backgroundOpacity;
  final double backgroundScale;
  final bool showBackgroundImage;

  @override
  Widget build(BuildContext context) {
    final colors =
        gradient ??
        const [
          AppColors.backgroundDeep,
          AppColors.background,
          AppColors.backgroundDeep,
        ];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          if (showBackgroundImage)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: backgroundOpacity,
                  child: Transform.scale(
                    scale: backgroundScale,
                    alignment: backgroundAlignment,
                    child: Image.asset(
                      'assets/reference/app_background.png',
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: -120,
            left: -70,
            child: _GlowOrb(
              color: topGlow ?? AppColors.primary.withValues(alpha: 0.28),
              size: 260,
            ),
          ),
          Positioned(
            bottom: -110,
            right: -80,
            child: _GlowOrb(
              color: bottomGlow ?? const Color(0xFF12396F),
              size: 280,
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.backgroundDeep.withValues(alpha: 0.72),
                        AppColors.background.withValues(alpha: 0.56),
                        AppColors.backgroundDeep.withValues(alpha: 0.78),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
