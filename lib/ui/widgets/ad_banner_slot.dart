import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:wakey/core/services/ad_service.dart';

class AdBannerSlot extends StatefulWidget {
  const AdBannerSlot({
    super.key,
    this.compact = false,
    this.large = false,
    this.customWidth,
    this.customHeight,
    this.marginTop = 12,
    this.marginBottom = 0,
  });

  final bool compact;
  final bool large;
  final int? customWidth;
  final int? customHeight;
  final double marginTop;
  final double marginBottom;

  @override
  State<AdBannerSlot> createState() => _AdBannerSlotState();
}

class _AdBannerSlotState extends State<AdBannerSlot> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    final adSize = (widget.customWidth != null && widget.customHeight != null)
        ? AdSize(width: widget.customWidth!, height: widget.customHeight!)
        : widget.large
        ? AdSize.mediumRectangle
        : (widget.compact ? AdSize.banner : AdSize.largeBanner);
    _bannerAd = BannerAd(
      adUnitId: AdService.bannerUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() => _loaded = true);
          }
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    final maxWidth = MediaQuery.of(context).size.width - 32;
    final adWidth = _bannerAd!.size.width.toDouble();
    final displayWidth = adWidth > maxWidth ? maxWidth : adWidth;
    return Container(
      margin: EdgeInsets.only(
        top: widget.marginTop,
        bottom: widget.marginBottom,
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: displayWidth,
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
