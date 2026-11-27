import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/iap_config.dart';

enum PurchaseOutcome { success, cancelled, failed }

/// Pro entitlement state (RevenueCat). Safe to call when purchases are off.
class ProService {
  ProService._();

  static final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  static bool _configured = false;

  static const String _welcomeShownKey = 'welcome_offer_shown';

  /// Loads the cached state first so the UI and ads know it at launch, then
  /// asks RevenueCat for the real one.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isPro.value = prefs.getBool(IAPConfig.premiumStatusKey) ?? false;
    } catch (e) {
      debugPrint('Pro cache skipped: $e');
    }
    if (!IAPConfig.enabled) return;
    try {
      await Purchases.configure(PurchasesConfiguration(IAPConfig.apiKey));
      _configured = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
    } catch (e) {
      debugPrint('RevenueCat init skipped: $e');
    }
  }

  static void _apply(CustomerInfo info) {
    final pro = info.entitlements.active.containsKey(IAPConfig.entitlementId);
    if (pro == isPro.value) return;
    isPro.value = pro;
    _persist(pro);
  }

  static Future<void> _persist(bool pro) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(IAPConfig.premiumStatusKey, pro);
    } catch (e) {
      debugPrint('Pro cache write failed: $e');
    }
  }

  /// Offerings from RevenueCat, or null when unavailable.
  static Future<Offerings?> offerings() async {
    if (!_configured) return null;
    try {
      return await Purchases.getOfferings();
    } catch (e) {
      debugPrint('Offerings failed: $e');
      return null;
    }
  }

  static Future<PurchaseOutcome> purchase(Package package) async {
    if (!_configured) return PurchaseOutcome.failed;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _apply(result.customerInfo);
      return isPro.value ? PurchaseOutcome.success : PurchaseOutcome.failed;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }
      debugPrint('Purchase failed: $e');
      return PurchaseOutcome.failed;
    } catch (e) {
      debugPrint('Purchase failed: $e');
      return PurchaseOutcome.failed;
    }
  }

  /// Restores earlier purchases. Returns true when Pro is active afterwards.
  static Future<bool> restore() async {
    if (!_configured) return false;
    try {
      _apply(await Purchases.restorePurchases());
    } catch (e) {
      debugPrint('Restore failed: $e');
    }
    return isPro.value;
  }

  /// True when a free feature limit applies (purchases on and not Pro).
  static bool get limited => IAPConfig.enabled && !isPro.value;

  /// The welcome offer is shown once, the first time a paywall is closed.
  static Future<bool> welcomeAvailable() async {
    if (!_configured || isPro.value) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_welcomeShownKey) ?? false) return false;
      final all = (await Purchases.getOfferings()).all;
      return all[IAPConfig.welcomeOfferingId] != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markWelcomeShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_welcomeShownKey, true);
    } catch (_) {}
  }
}
