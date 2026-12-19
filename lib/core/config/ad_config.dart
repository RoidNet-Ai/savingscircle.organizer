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

  static bool get _android => Platform.isAndroid;

  static String get bannerUnitId => kReleaseMode
      ? (_android ? _bannerAndroid : _bannerIos)
      : (_testBannerAndroid);

  static String get interstitialUnitId => kReleaseMode
      ? (_android ? _interstitialAndroid : _interstitialIos)
      : (_testInterstitialAndroid);

  static String get appOpenUnitId => kReleaseMode
      ? (_android ? _appOpenAndroid : _appOpenIos)
      : (_testAppOpenAndroid);

  /// True only when a real unit id is configured for this build.
  /// No test id is ever used as a fallback: without a real unit the app
  /// shows no ads at all.
  static bool get isConfigured => bannerUnitId.isNotEmpty;
}
