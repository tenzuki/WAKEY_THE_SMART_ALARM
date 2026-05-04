import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';

/// Google Play product IDs — must match exactly what you create in Play Console.
class WakeyProductIds {
  WakeyProductIds._();
  static const String premiumLifetime = 'wakey_premium_lifetime';
  static const String premiumMonthly = 'wakey_premium_monthly';
  static const String adFreeLifetime = 'wakey_ad_free_lifetime';

  static const Set<String> all = {
    premiumLifetime,
    premiumMonthly,
    adFreeLifetime,
  };
}

/// Result returned from [BillingService.buy].
enum BillingResult {
  success,
  pending,
  storeUnavailable,
  productNotFound,
  userCancelled,
  error,
}

class BillingService {
  BillingService._();

  static StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  static WidgetRef? _ref;

  // ─── Initialisation ────────────────────────────────────────────────────────

  /// Call once from [main.dart] after ProviderScope is ready.
  static Future<void> initialize(WidgetRef ref) async {
    _ref = ref;

    // Play Billing only on Android
    if (!Platform.isAndroid) return;

    final available = await InAppPurchase.instance.isAvailable();
    if (!available) {
      debugPrint('[Billing] Play Billing not available on this device.');
      return;
    }

    // Listen to all purchase updates (new + restored)
    _purchaseSub?.cancel();
    _purchaseSub = InAppPurchase.instance.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (Object e) => debugPrint('[Billing] purchaseStream error: $e'),
    );

    // Restore previous purchases on every launch
    await InAppPurchase.instance.restorePurchases();
  }

  static void dispose() {
    _purchaseSub?.cancel();
    _purchaseSub = null;
    _ref = null;
  }

  // ─── Purchase flow ──────────────────────────────────────────────────────────

  /// Initiates a purchase. Returns a [BillingResult] describing the outcome.
  /// The actual entitlement is granted asynchronously via [_onPurchaseUpdate].
  static Future<BillingResult> buy(String productId) async {
    if (!Platform.isAndroid) return BillingResult.storeUnavailable;

    final available = await InAppPurchase.instance.isAvailable();
    if (!available) return BillingResult.storeUnavailable;

    // Fetch product details from Play
    final response = await InAppPurchase.instance.queryProductDetails(
      {productId},
    );

    if (response.productDetails.isEmpty) {
      debugPrint('[Billing] Product not found: $productId');
      debugPrint('[Billing] Not found IDs: ${response.notFoundIDs}');
      return BillingResult.productNotFound;
    }

    final product = response.productDetails.first;
    final isSubscription = productId == WakeyProductIds.premiumMonthly;

    final param = PurchaseParam(productDetails: product);

    try {
      final initiated = isSubscription
          ? await InAppPurchase.instance.buyNonConsumable(
              purchaseParam: param,
            )
          : await InAppPurchase.instance.buyNonConsumable(
              purchaseParam: param,
            );

      return initiated ? BillingResult.pending : BillingResult.error;
    } catch (e) {
      debugPrint('[Billing] buy() error: $e');
      return BillingResult.error;
    }
  }

  // ─── Purchase stream handler ────────────────────────────────────────────────

  static Future<void> _onPurchaseUpdate(
    List<PurchaseDetails> purchases,
  ) async {
    for (final p in purchases) {
      debugPrint('[Billing] Purchase update: ${p.productID} → ${p.status}');

      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _grantEntitlement(p.productID);
          if (p.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(p);
          }

        case PurchaseStatus.error:
          debugPrint('[Billing] Purchase error: ${p.error}');

        case PurchaseStatus.canceled:
          debugPrint('[Billing] Purchase cancelled by user.');

        case PurchaseStatus.pending:
          debugPrint('[Billing] Purchase pending (awaiting bank/carrier).');
      }
    }
  }

  static Future<void> _grantEntitlement(String productId) async {
    final ref = _ref;
    if (ref == null) return;

    final notifier = ref.read(monetizationControllerProvider.notifier);

    switch (productId) {
      case WakeyProductIds.premiumLifetime:
        await notifier.setPremiumEnabled(true);
        debugPrint('[Billing] ✅ Lifetime premium granted.');

      case WakeyProductIds.premiumMonthly:
        // Grant 31 days to cover slight delays in subscription renewal signals
        await notifier.setMonthlyPremiumForDays(31);
        debugPrint('[Billing] ✅ Monthly premium granted (31 days).');

      case WakeyProductIds.adFreeLifetime:
        await notifier.setAdFreeLifetimeEnabled(true);
        debugPrint('[Billing] ✅ Ad-free lifetime granted.');

      default:
        debugPrint('[Billing] Unknown product ID: $productId');
    }
  }
}
