import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  // ── REAL IDs ────────────────────────────────────────────────────────────
  static const String bannerUnitId   = 'ca-app-pub-7659344047517802/4763341318';
  static const String rewardedUnitId = 'ca-app-pub-7659344047517802/5972481200';

  // ── GOOGLE TEST IDs (uncomment for local dev before AdMob is approved) ───
  // static const String bannerUnitId   = 'ca-app-pub-3940256099942544/6300978111';
  // static const String rewardedUnitId = 'ca-app-pub-3940256099942544/5224354917';

  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
    // Register physical test devices so AdMob serves test ads during development.
    // The ID comes from the logcat line:
    //   "Use RequestConfiguration.Builder().setTestDeviceIds(...)"
    MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        testDeviceIds: [
          '0392CC1093C43482AB949D8176B2A8BF', // Xiaomi 23127PN0CG (dev device)
        ],
      ),
    );
  }

  static Future<bool> showRewardedAd({
    required Future<void> Function() onRewarded,
  }) async {
    RewardedAd? ad;
    var rewardEarned = false;
    final loadCompleter = Completer<bool>();
    RewardedAd.load(
      adUnitId: rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (loadedAd) {
          ad = loadedAd;
          loadCompleter.complete(true);
        },
        onAdFailedToLoad: (_) {
          loadCompleter.complete(false);
        },
      ),
    );
    final loaded = await loadCompleter.future;
    if (!loaded) {
      return false;
    }
    if (ad == null) {
      return false;
    }

    final completer = Completer<bool>();
    ad!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        completer.complete(rewardEarned);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        completer.complete(false);
      },
    );

    ad!.show(
      onUserEarnedReward: (ad, reward) async {
        rewardEarned = true;
        await onRewarded();
      },
    );

    return completer.future;
  }
}
