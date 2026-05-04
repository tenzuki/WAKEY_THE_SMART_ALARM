import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _premiumEnabledKey = 'premium_enabled';
const _adFreeLifetimeEnabledKey = 'ad_free_lifetime_enabled';
const _trialExpiryAtMillisKey = 'trial_expiry_at_millis';
const _monthlyPremiumExpiryAtMillisKey = 'monthly_premium_expiry_at_millis';

class MonetizationState {
  const MonetizationState({
    required this.premiumEnabled,
    required this.adFreeLifetimeEnabled,
    required this.nowMillis,
    this.trialExpiryAtMillis,
    this.monthlyPremiumExpiryAtMillis,
    this.isLoading = false,
  });

  final bool premiumEnabled;
  final bool adFreeLifetimeEnabled;
  final int nowMillis;
  final int? trialExpiryAtMillis;
  final int? monthlyPremiumExpiryAtMillis;
  final bool isLoading;

  bool get isTrialActive =>
      trialExpiryAtMillis != null && trialExpiryAtMillis! > nowMillis;

  bool get isMonthlyPremiumActive =>
      monthlyPremiumExpiryAtMillis != null &&
      monthlyPremiumExpiryAtMillis! > nowMillis;

  bool get hasPremiumAccess =>
      premiumEnabled || isTrialActive || isMonthlyPremiumActive;

  bool get adsRemoved => hasPremiumAccess || adFreeLifetimeEnabled;

  Duration get trialRemaining {
    if (!isTrialActive) {
      return Duration.zero;
    }
    return Duration(milliseconds: trialExpiryAtMillis! - nowMillis);
  }

  MonetizationState copyWith({
    bool? premiumEnabled,
    bool? adFreeLifetimeEnabled,
    int? nowMillis,
    int? trialExpiryAtMillis,
    bool clearTrialExpiry = false,
    int? monthlyPremiumExpiryAtMillis,
    bool clearMonthlyPremiumExpiry = false,
    bool? isLoading,
  }) {
    return MonetizationState(
      premiumEnabled: premiumEnabled ?? this.premiumEnabled,
      adFreeLifetimeEnabled: adFreeLifetimeEnabled ?? this.adFreeLifetimeEnabled,
      nowMillis: nowMillis ?? this.nowMillis,
      trialExpiryAtMillis: clearTrialExpiry
          ? null
          : (trialExpiryAtMillis ?? this.trialExpiryAtMillis),
      monthlyPremiumExpiryAtMillis: clearMonthlyPremiumExpiry
          ? null
          : (monthlyPremiumExpiryAtMillis ?? this.monthlyPremiumExpiryAtMillis),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

final monetizationControllerProvider =
    StateNotifierProvider<MonetizationController, MonetizationState>((ref) {
      return MonetizationController();
    });

class MonetizationController extends StateNotifier<MonetizationState> {
  MonetizationController()
    : super(
        MonetizationState(
          premiumEnabled: false,
          adFreeLifetimeEnabled: false,
          nowMillis: DateTime.now().millisecondsSinceEpoch,
          isLoading: true,
        ),
      ) {
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      state = state.copyWith(nowMillis: now);
    });
  }

  late final Timer _ticker;

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> reload() => _load();

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trialExpiry = prefs.getInt(_trialExpiryAtMillisKey);
    final monthlyExpiry = prefs.getInt(_monthlyPremiumExpiryAtMillisKey);

    final normalizedTrial = (trialExpiry != null && trialExpiry > now)
        ? trialExpiry
        : null;
    final normalizedMonthly = (monthlyExpiry != null && monthlyExpiry > now)
        ? monthlyExpiry
        : null;

    if (trialExpiry != normalizedTrial) {
      if (normalizedTrial == null) {
        await prefs.remove(_trialExpiryAtMillisKey);
      }
    }
    if (monthlyExpiry != normalizedMonthly) {
      if (normalizedMonthly == null) {
        await prefs.remove(_monthlyPremiumExpiryAtMillisKey);
      }
    }

    state = state.copyWith(
      premiumEnabled: prefs.getBool(_premiumEnabledKey) ?? false,
      adFreeLifetimeEnabled: prefs.getBool(_adFreeLifetimeEnabledKey) ?? false,
      trialExpiryAtMillis: normalizedTrial,
      clearTrialExpiry: normalizedTrial == null,
      monthlyPremiumExpiryAtMillis: normalizedMonthly,
      clearMonthlyPremiumExpiry: normalizedMonthly == null,
      nowMillis: now,
      isLoading: false,
    );
  }

  Future<void> startRewardedTrial24h() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final expiry = now + const Duration(hours: 24).inMilliseconds;
    await prefs.setInt(_trialExpiryAtMillisKey, expiry);
    state = state.copyWith(
      trialExpiryAtMillis: expiry,
      nowMillis: now,
      isLoading: false,
    );
  }

  Future<void> setPremiumEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumEnabledKey, enabled);
    state = state.copyWith(premiumEnabled: enabled);
  }

  Future<void> setAdFreeLifetimeEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adFreeLifetimeEnabledKey, enabled);
    state = state.copyWith(adFreeLifetimeEnabled: enabled);
  }

  Future<void> setMonthlyPremiumForDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final expiry = now + Duration(days: days).inMilliseconds;
    await prefs.setInt(_monthlyPremiumExpiryAtMillisKey, expiry);
    state = state.copyWith(monthlyPremiumExpiryAtMillis: expiry, nowMillis: now);
  }

  bool isPremiumToneLocked(String toneUri) {
    if (state.hasPremiumAccess) {
      return false;
    }
    final level = _toneLevel(toneUri);
    return level > 5;
  }

  static int _toneLevel(String toneUri) {
    final match = RegExp(r'grandma_level_(\d+)').firstMatch(toneUri);
    return int.tryParse(match?.group(1) ?? '') ?? 1;
  }
}
