import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savings_circle/core/theme/app_theme.dart';
import 'package:savings_circle/features/circles/circle_editor_page.dart';
import 'package:savings_circle/features/circles/circle_widgets.dart';

/// WCAG AA audit: 4.5:1 for body text, 3:1 for large text and icons.
void main() {
  for (final brightness in Brightness.values) {
    for (final seed in kCircleColors) {
      final label = '${brightness.name} 0x${seed.toRadixString(16)}';
      final scheme = appTheme(brightness, Color(seed)).colorScheme;

      test('theme text pairs meet 4.5:1 ($label)', () {
        final pairs = <String, List<Color>>{
          'onSurface/surface': [scheme.onSurface, scheme.surface],
          'onSurfaceVariant/surface': [scheme.onSurfaceVariant, scheme.surface],
          'onSurfaceVariant/card': [
            scheme.onSurfaceVariant,
            scheme.surfaceContainerLow
          ],
          'onSurfaceVariant/field': [
            scheme.onSurfaceVariant,
            scheme.surfaceContainerHighest
          ],
          'onPrimary/primary': [scheme.onPrimary, scheme.primary],
          'onPrimaryContainer/primaryContainer': [
            scheme.onPrimaryContainer,
            scheme.primaryContainer
          ],
          'onSecondaryContainer/secondaryContainer': [
            scheme.onSecondaryContainer,
            scheme.secondaryContainer
          ],
          'primary/surface': [scheme.primary, scheme.surface],
          'primary/card': [scheme.primary, scheme.surfaceContainerLow],
          'onError/error': [scheme.onError, scheme.error],
        };
        pairs.forEach((name, c) {
          expect(contrastRatio(c[0], c[1]), greaterThanOrEqualTo(4.5),
              reason: '$name in $label');
        });
      });

      test('status pills meet 4.5:1 ($label)', () {
        for (final color in [
          const Color(0xFF2E7D32),
          const Color(0xFFE65100),
          scheme.primary,
          scheme.error,
          scheme.onSurfaceVariant,
        ]) {
          final fill = Color.alphaBlend(
              color.withValues(alpha: 0.16), scheme.surfaceContainerLow);
          final text = readableOn(color, fill, minRatio: 5);
          expect(contrastRatio(text, fill), greaterThanOrEqualTo(4.5),
              reason: 'pill 0x${color.toARGB32().toRadixString(16)} in $label');
        }
      });
    }
  }

  test('white icons on circle colors meet 3:1', () {
    for (final c in kCircleColors) {
      expect(contrastRatio(Colors.white, Color(c)), greaterThanOrEqualTo(3.0),
          reason: '0x${c.toRadixString(16)}');
    }
  });

  test('paid-out green avatar and summary gradient keep contrast', () {
    expect(contrastRatio(Colors.white, const Color(0xFF2E7D32)),
        greaterThanOrEqualTo(4.5));
    final scheme = appTheme(Brightness.light, Color(kCircleColors.first))
        .colorScheme;
    final end = Color.lerp(scheme.primary, Colors.black, 0.22)!;
    expect(contrastRatio(scheme.onPrimary, end), greaterThanOrEqualTo(4.5));
  });
}
