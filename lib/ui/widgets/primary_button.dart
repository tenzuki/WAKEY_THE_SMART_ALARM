import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/ui/widgets/animated_scale_button.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AppColors.primary,
    this.height = 54,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final double height;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active = enabled && onPressed != null;
    return SizedBox(
      height: height,
      child: AnimatedScaleButton(
        onPressed: active ? onPressed : null,
        child: ElevatedButton.icon(
          icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
          onPressed: null, // Handled by AnimatedScaleButton
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: active ? color : color.withValues(alpha: 0.5),
            disabledBackgroundColor: active ? color : color.withValues(alpha: 0.35),
            disabledForegroundColor: Colors.white,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            minimumSize: const Size.fromHeight(54),
          ),
          label: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
