/// Ad slot placeholders for a future AdMob integration.
///
/// Ads are intentionally NOT wired: no SDK, no unit ids, nothing renders.
/// `AdSlot` widgets in the UI read `adsEnabled` and collapse to zero size,
/// so enabling ads later is a config change, not a layout change.
class AdConfig {
  static const bool adsEnabled = false;

  static const String admobAppIdAndroid = '';
  static const String admobAppIdIos = '';

  static const String bannerAndroid = '';
  static const String interstitialAndroid = '';
  static const String rewardedAndroid = '';
  static const String appOpenAndroid = '';

  static const String bannerIos = '';
  static const String interstitialIos = '';
  static const String rewardedIos = '';
  static const String appOpenIos = '';

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';
}
