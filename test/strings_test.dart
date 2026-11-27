import 'package:flutter_test/flutter_test.dart';
import 'package:savings_circle/core/l10n/strings.dart';

Set<String> placeholders(String v) =>
    RegExp(r'\{(\w+)\}').allMatches(v).map((m) => m.group(1)!).toSet();

void main() {
  final tables = Strings.tables;
  final en = tables['en']!;

  test('every language has every key with the same placeholders', () {
    for (final code in ['ar', 'fr', 'es']) {
      final t = tables[code]!;
      expect(t.keys.toSet(), en.keys.toSet(), reason: code);
      for (final k in en.keys) {
        expect(t[k]!.trim(), isNotEmpty, reason: '$code $k');
        expect(placeholders(t[k]!), placeholders(en[k]!), reason: '$code $k');
      }
    }
  });
}
