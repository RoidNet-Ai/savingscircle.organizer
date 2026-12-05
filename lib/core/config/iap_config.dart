import 'dart:io';

import 'package:flutter/foundation.dart';

/// RevenueCat and product configuration.
///
/// The public SDK keys are injected at build time so no key lives in the repo:
///   --dart-define=RC_KEY_ANDROID=goog_xxx --dart-define=RC_KEY_IOS=appl_xxx
/// While a key is empty, purchases are off and every feature stays free, so a
/// build without keys can never lock a user out of something they cannot buy.
class IAPConfig {
  static const String _keyAndroid = String.fromEnvironment('RC_KEY_ANDROID');
  static const String _keyIos = String.fromEnvironment('RC_KEY_IOS');

  /// RevenueCat entitlement that unlocks Pro.
  static const String entitlementId = 'pro';

  /// RevenueCat offering ids. Prices and products are read from the offerings
  /// at runtime, so they can change in the dashboard without an app update.
  static const String welcomeOfferingId = 'welcome';

  /// Store product ids, to create in Play Console, App Store Connect and
  /// RevenueCat: `com.roidnet.<app>.<product>`.
  static const String productMonthly = 'com.roidnet.savingscircle.pro_monthly';
  static const String productYearly = 'com.roidnet.savingscircle.pro_yearly';
  static const String productLifetime =
      'com.roidnet.savingscircle.pro_lifetime';
  static const String productYearlyWelcome =
      'com.roidnet.savingscircle.pro_yearly_welcome';

  /// Free plan limit: circles a free user can create.
  static const int freeCircleLimit = 1;

  /// Free plan limit: members in one circle. The 7th member needs Premium.
  static const int freeMemberLimit = 6;

  static const String premiumStatusKey = 'is_premium';

  static String get apiKey => Platform.isIOS ? _keyIos : _keyAndroid;

  static bool get enabled =>
      !kIsWeb &&
      (Platform.isAndroid || Platform.isIOS) &&
      !Platform.environment.containsKey('FLUTTER_TEST') &&
      apiKey.isNotEmpty;
}
