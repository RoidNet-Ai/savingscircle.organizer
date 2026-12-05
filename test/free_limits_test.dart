import 'package:flutter_test/flutter_test.dart';
import 'package:savings_circle/core/config/iap_config.dart';
import 'package:savings_circle/core/l10n/strings.dart';

void main() {
  test('free plan: 1 circle, up to 6 members', () {
    expect(IAPConfig.freeCircleLimit, 1);
    expect(IAPConfig.freeMemberLimit, 6);
  });
  test('members paywall reason exists in every language', () {
    for (final e in Strings.tables.entries) {
      expect(e.value['paywallReasonMembers'], isNotNull, reason: e.key);
    }
  });
}
