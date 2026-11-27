/// Subscription placeholders for a future RevenueCat integration.
///
/// Payments are intentionally NOT wired: no SDK, no keys, no entitlements
/// checks. The premium page reads product ids from here so wiring later is a
/// one-file change.
class IAPConfig {
  static const String monthlyId = 'savingscircle.monthly';
  static const String yearlyId = 'savingscircle.yearly';

  static const Set<String> allProductIds = {monthlyId, yearlyId};

  static const String premiumStatusKey = 'is_premium';

  /// Until payments are wired by the owner, every feature is free.
  static const bool paymentsEnabled = false;
}
