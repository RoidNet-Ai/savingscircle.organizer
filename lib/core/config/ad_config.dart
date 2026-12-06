import 'dart:io';

import 'package:flutter/foundation.dart';

/// AdMob configuration. Release builds use the real ids, debug and profile
/// builds use Google's official test ids so we never click our own ads.
///
/// Formats in use: adaptive banner (bottom of the main tabs), interstitial
/// (after a circle is saved), app open (return from background).
class AdConfig {
  /// Off under `flutter test` so widget tests never touch platform channels.
  static final bool adsEnabled =
      !kIsWeb && (Platform.isAndroid || Platform.isIOS) &&
          !Platform.environment.containsKey('FLUTTER_TEST');

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'PG';

  // Real ids (release builds only).
  static const String _bannerAndroid = 'ca-app-pub-1953373847953177/3684304453';
  static const String _interstitialAndroid =
      'ca-app-pub-1953373847953177/2371222782';
  static const String _appOpenAndroid = 'ca-app-pub-1953373847953177/1058141112';
  static const String _bannerIos = 'ca-app-pub-1953373847953177/7645857237';
  static const String _interstitialIos =
      'ca-app-pub-1953373847953177/2509080629';
  static const String _appOpenIos = 'ca-app-pub-1953373847953177/2696312376';
  // Declared from his AdMob file (6 Dec 2026). These formats are not
  // served by this app today; the IDs are recorded so nothing is lost.
  static const String rewardedAndroid =
      'ca-app-pub-1953373847953177/3172509420';
  static const String rewardedIos = 'ca-app-pub-1953373847953177/7918762936';
  static const String nativeAndroid = 'ca-app-pub-1953373847953177/5481823041';
  static const String nativeIos = 'ca-app-pub-1953373847953177/7113781875';

  // Google test ids.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2435281174';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testAppOpenAndroid =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testAppOpenIos = 'ca-app-pub-3940256099942544/5575463023';

  static bool get _android => Platform.isAndroid;

  static String get bannerUnitId => kReleaseMode
      ? (_android ? _bannerAndroid : _bannerIos)
      : (_android ? _testBannerAndroid : _testBannerIos);

  static String get interstitialUnitId => kReleaseMode
      ? (_android ? _interstitialAndroid : _interstitialIos)
      : (_android ? _testInterstitialAndroid : _testInterstitialIos);

  static String get appOpenUnitId => kReleaseMode
      ? (_android ? _appOpenAndroid : _appOpenIos)
      : (_android ? _testAppOpenAndroid : _testAppOpenIos);
}
