import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/services/ad_service.dart';
import 'package:wakey/core/services/billing_service.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/ui/widgets/ad_banner_slot.dart';
import 'package:wakey/ui/widgets/primary_button.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});
  static const route = '/premium';

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool _loadingLifetime = false;
  bool _loadingMonthly = false;
  bool _loadingAdFree = false;

  Future<void> _buyLifetime() async {
    setState(() => _loadingLifetime = true);
    final result = await BillingService.buy(WakeyProductIds.premiumLifetime);
    if (!mounted) return;
    setState(() => _loadingLifetime = false);
    _handleResult(result, 'Lifetime Premium');
  }

  Future<void> _buyMonthly() async {
    setState(() => _loadingMonthly = true);
    final result = await BillingService.buy(WakeyProductIds.premiumMonthly);
    if (!mounted) return;
    setState(() => _loadingMonthly = false);
    _handleResult(result, 'Monthly Premium');
  }

  Future<void> _buyAdFree() async {
    setState(() => _loadingAdFree = true);
    final result = await BillingService.buy(WakeyProductIds.adFreeLifetime);
    if (!mounted) return;
    setState(() => _loadingAdFree = false);
    _handleResult(result, 'Remove Ads');
  }

  void _handleResult(BillingResult result, String label) {
    switch (result) {
      case BillingResult.pending:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchase opened — complete it in the Play Store sheet.')),
        );
      case BillingResult.success:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label activated! 🎉')),
        );
      case BillingResult.userCancelled:
        break;
      case BillingResult.productNotFound:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product unavailable. Sign in to Google Play and try again.')),
        );
      case BillingResult.storeUnavailable:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google Play Store is unavailable right now.')),
        );
      case BillingResult.error:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchase failed. Please try again.')),
        );
    }
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final monetization = ref.watch(monetizationControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Wakey Premium')),
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              // ── Status cards ──────────────────────────────────────────────
              _Card(
                title: 'Lifetime Premium',
                body: monetization.premiumEnabled
                    ? 'Active — all features unlocked forever.'
                    : 'One-time purchase. Never pay again.',
                trailing: monetization.premiumEnabled ? 'ACTIVE' : '₹599',
              ),
              _Card(
                title: 'Monthly Premium',
                body: monetization.isMonthlyPremiumActive
                    ? 'Active — renews every 30 days.'
                    : 'Subscribe for full access. Cancel anytime.',
                trailing: monetization.isMonthlyPremiumActive ? 'ACTIVE' : '₹199/mo',
              ),
              _Card(
                title: 'Remove Ads (Lifetime)',
                body: monetization.adFreeLifetimeEnabled
                    ? 'Active — banner ads removed forever.'
                    : 'Remove all banner ads permanently.',
                trailing: monetization.adFreeLifetimeEnabled ? 'ACTIVE' : '₹99',
              ),
              _Card(
                title: '24h Rewarded Trial',
                body: monetization.isTrialActive
                    ? 'Trial active: ${_fmt(monetization.trialRemaining)} remaining'
                    : 'Watch one 30-sec ad — unlock everything for 24 hours.',
                trailing: monetization.isTrialActive ? 'ACTIVE' : '24H',
              ),
              const SizedBox(height: 16),

              // ── Action buttons ─────────────────────────────────────────────
              PrimaryButton(
                label: monetization.isTrialActive
                    ? 'Watch Ad: Reset 24h Trial'
                    : 'Watch Ad: Unlock Premium for 24h',
                onPressed: () async {
                  final ok = await AdService.showRewardedAd(
                    onRewarded: () async {
                      await ref
                          .read(monetizationControllerProvider.notifier)
                          .startRewardedTrial24h();
                    },
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? '🎉 Premium unlocked for 24 hours!'
                            : 'Ad unavailable. Please try again.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              if (!monetization.premiumEnabled) ...[
                PrimaryButton(
                  label: _loadingLifetime
                      ? 'Opening store…'
                      : 'Buy Lifetime Premium  ₹599',
                  color: const Color(0xFF1F3A6E),
                  onPressed: _loadingLifetime ? null : _buyLifetime,
                ),
                const SizedBox(height: 10),
              ],

              if (!monetization.isMonthlyPremiumActive &&
                  !monetization.premiumEnabled) ...[
                PrimaryButton(
                  label: _loadingMonthly
                      ? 'Opening store…'
                      : 'Subscribe Monthly  ₹199/month',
                  color: const Color(0xFF1F3A6E),
                  onPressed: _loadingMonthly ? null : _buyMonthly,
                ),
                const SizedBox(height: 10),
              ],

              if (!monetization.adFreeLifetimeEnabled &&
                  !monetization.premiumEnabled) ...[
                PrimaryButton(
                  label: _loadingAdFree
                      ? 'Opening store…'
                      : 'Remove Ads Forever  ₹99',
                  color: AppColors.surfaceSoft,
                  onPressed: _loadingAdFree ? null : _buyAdFree,
                ),
                const SizedBox(height: 10),
              ],

              const SizedBox(height: 6),
              const Text(
                'Purchases are processed securely by Google Play. '
                'Subscriptions auto-renew \u2014 cancel anytime in Play Store.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.5),
                textAlign: TextAlign.center,
              ),
              if (!monetization.adsRemoved) ...[
                const SizedBox(height: 14),
                const AdBannerSlot(
                  customWidth: 470,
                  customHeight: 70,
                  marginTop: 0,
                  marginBottom: 8,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.body,
    required this.trailing,
  });

  final String title;
  final String body;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              trailing,
              style: const TextStyle(
                color: AppColors.primarySoft,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
