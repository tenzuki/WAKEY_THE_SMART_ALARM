import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onTapAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onTapAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onTapAction,
            child: Text(
              actionLabel!,
              style: const TextStyle(
                color: AppColors.primarySoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
