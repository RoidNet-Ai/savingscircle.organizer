import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

Future<T?> real<T>(WidgetTester t, Future<T> Function() f) => t.runAsync(f);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('buy every package (Test Store)', (t) async {
    const key = String.fromEnvironment('RC_ANDROID_KEY');
    expect(key.isNotEmpty, true);
    await real(t, () => Purchases.configure(PurchasesConfiguration(key)));
    final offerings = await real(t, () => Purchases.getOfferings());
    var n = 0;
    final stamp = DateTime.now().millisecondsSinceEpoch;
    for (final o in offerings!.all.values) {
      for (final p in o.availablePackages) {
        n++;
        final uid = 'e2e_${stamp}_$n';
        final prod = p.storeProduct.identifier;
        try {
          await real(t, () => Purchases.logIn(uid));
          final r = await real(t, () => Purchases.purchase(PurchaseParams.package(p)))
              .timeout(const Duration(seconds: 120));
          final info = r!.customerInfo;
          debugPrint('E2E_RESULT|${o.identifier}|${p.identifier}|$prod|$uid|ents=${info.entitlements.active.keys.toList()}|txns=${info.nonSubscriptionTransactions.map((x) => x.productIdentifier).toList()}|subs=${info.activeSubscriptions}|price=${p.storeProduct.priceString}');
        } catch (e) {
          debugPrint('E2E_RESULT|${o.identifier}|${p.identifier}|$prod|$uid|ERROR $e');
        }
      }
    }
    debugPrint('E2E_COUNT=$n');
    expect(n > 0, true);
  }, timeout: const Timeout(Duration(minutes: 40)));
}
