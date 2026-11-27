import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../iap/pro_service.dart';
import 'ad_service.dart';

/// Adaptive banner. Takes no space until an ad has loaded.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _loading = false;
  int _delay = 2;

  @override
  void initState() {
    super.initState();
    AdService.ready.addListener(_maybeLoad);
    ProService.isPro.addListener(_onProChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoad());
  }

  void _onProChanged() {
    if (ProService.isPro.value) {
      _ad?.dispose();
      _ad = null;
      if (mounted) setState(() => _loaded = false);
    }
  }

  Future<void> _maybeLoad() async {
    if (!AdConfig.adsEnabled || !AdService.ready.value) return;
    if (ProService.isPro.value) return;
    if (_loading || _loaded || !mounted) return;
    _loading = true;
    final width = MediaQuery.of(context).size.width.truncate();
    final size =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) {
      _loading = false;
      return;
    }
    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (a) {
          _delay = 2;
          _loading = false;
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (a, error) {
          a.dispose();
          _ad = null;
          _loading = false;
          if (mounted) setState(() => _loaded = false);
          Future.delayed(Duration(seconds: _delay), _maybeLoad);
          _delay = (_delay * 2).clamp(2, 64);
        },
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  void dispose() {
    AdService.ready.removeListener(_maybeLoad);
    ProService.isPro.removeListener(_onProChanged);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null || ProService.isPro.value) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
