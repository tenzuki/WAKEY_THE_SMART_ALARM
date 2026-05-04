import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/services/ad_service.dart';
import 'package:wakey/core/services/billing_service.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';

/// Shown when the 24-hour rewarded trial has just expired.
/// Offers three options:
///  1. Watch another 30-second ad → reset 24-hour trial
///  2. Buy lifetime premium — ₹599
///  3. Buy monthly premium — ₹199/month
Future<void> showTrialExpiredDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _TrialExpiredDialog(ref: ref),
  );
}

class _TrialExpiredDialog extends ConsumerStatefulWidget {
  const _TrialExpiredDialog({required this.ref});
  final WidgetRef ref;

  @override
  ConsumerState<_TrialExpiredDialog> createState() =>
      _TrialExpiredDialogState();
}

class _TrialExpiredDialogState extends ConsumerState<_TrialExpiredDialog> {
  bool _loading = false;

  Future<void> _watchAd() async {
    setState(() => _loading = true);
    final ok = await AdService.showRewardedAd(
      onRewarded: () async {
        await ref
            .read(monetizationControllerProvider.notifier)
            .startRewardedTrial24h();
      },
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎉 Premium unlocked for another 24 hours!'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad unavailable. Please try again.')),
      );
    }
  }

  Future<void> _buyLifetime() async {
    setState(() => _loading = true);
    final result = await BillingService.buy(WakeyProductIds.premiumLifetime);
    if (!mounted) return;
    setState(() => _loading = false);
    _handleBillingResult(result, 'Lifetime Premium');
  }

  Future<void> _buyMonthly() async {
    setState(() => _loading = true);
    final result = await BillingService.buy(WakeyProductIds.premiumMonthly);
    if (!mounted) return;
    setState(() => _loading = false);
    _handleBillingResult(result, 'Monthly Premium');
  }

  void _handleBillingResult(BillingResult result, String label) {
    switch (result) {
      case BillingResult.pending:
        // Purchase sheet opened — close dialog and wait for stream callback
        Navigator.of(context).pop();
      case BillingResult.success:
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label activated! Enjoy Wakey Premium 🎉')),
        );
      case BillingResult.userCancelled:
        // Stay on dialog, no snackbar needed
        break;
      case BillingResult.productNotFound:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Product not found. Make sure you are signed into Google Play.',
            ),
          ),
        );
      case BillingResult.storeUnavailable:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Play is unavailable. Try again later.'),
          ),
        );
      case BillingResult.error:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong. Please try again.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF07172E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.15),
              ),
              child: const Icon(
                Icons.timer_off_outlined,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            // Title
            Text(
              'Trial Expired',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your 24-hour premium trial has ended.\nChoose how to continue:',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, height: 1.45),
            ),
            const SizedBox(height: 24),

            // Option 1 — Watch ad
            _loading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: CircularProgressIndicator(),
                  )
                : _OptionButton(
                    icon: Icons.play_circle_fill_rounded,
                    iconColor: const Color(0xFF4DB6FF),
                    label: 'Watch a 30-sec Ad',
                    sublabel: 'Unlock all premium features for 24 hours — free',
                    onTap: _watchAd,
                    highlighted: true,
                  ),
            const SizedBox(height: 10),

            // Option 2 — Lifetime
            _OptionButton(
              icon: Icons.workspace_premium_rounded,
              iconColor: const Color(0xFFFFD700),
              label: 'Lifetime Premium  ₹599',
              sublabel: 'One-time purchase, premium forever',
              onTap: _loading ? () {} : _buyLifetime,
            ),
            const SizedBox(height: 10),

            // Option 3 — Monthly
            _OptionButton(
              icon: Icons.calendar_month_rounded,
              iconColor: const Color(0xFF80FFAA),
              label: 'Monthly Premium  ₹199/mo',
              sublabel: 'Subscribe and cancel anytime',
              onTap: _loading ? () {} : _buyMonthly,
            ),

            const SizedBox(height: 18),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Maybe later',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.sublabel,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String sublabel;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: highlighted
                ? const LinearGradient(
                    colors: [Color(0xFF1554CC), AppColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: highlighted ? null : AppColors.surface,
            border: Border.all(
              color: highlighted
                  ? AppColors.primary.withValues(alpha: 0.6)
                  : AppColors.divider,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sublabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: highlighted
                            ? Colors.white.withValues(alpha: 0.75)
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
