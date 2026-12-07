import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:savings_circle/main.dart' as app;

Future<void> wait(WidgetTester t, double sec) async {
  final end = (sec * 10).round();
  for (var i = 0; i < end; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await t.pump();
  }
}

Future<bool> tapText(WidgetTester t, String text, {double after = 1.6}) async {
  final f = find.text(text, skipOffstage: false);
  if (f.evaluate().isEmpty) {
    debugPrint('STEP-MISS: $text');
    return false;
  }
  try {
    await t.ensureVisible(f.first);
    await wait(t, 0.4);
    await t.tap(f.first, warnIfMissed: false);
    debugPrint('STEP-OK: $text');
  } catch (e) {
    debugPrint('STEP-ERR: $text $e');
    return false;
  }
  await wait(t, after);
  return true;
}

Future<void> goBack(WidgetTester t) async {
  final back = find.byType(BackButton);
  final close = find.byIcon(Icons.close_rounded);
  final arrow = find.byIcon(Icons.arrow_back_rounded);
  for (final f in [back, close, arrow]) {
    if (f.evaluate().isNotEmpty) {
      await t.tap(f.first, warnIfMissed: false);
      await wait(t, 1.5);
      return;
    }
  }
  await t.binding.handlePopRoute();
  await wait(t, 1.5);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('review flow', (t) async {
    app.main();
    await wait(t, 6); // splash

    // 1. Onboarding (first launch)
    for (var i = 0; i < 4; i++) {
      if (!await tapText(t, 'Next')) break;
    }
    await tapText(t, "Get started", after: 5); // opens paywall

    // 2. Paywall as shown after onboarding
    await wait(t, 3);
    await tapText(t, 'Restore purchases', after: 4);
    await goBack(t);
    await wait(t, 2);
    // welcome offer paywall may follow
    if (find.text('One-time welcome offer').evaluate().isNotEmpty) {
      await goBack(t);
    }
    await wait(t, 2);

    // 3. Create a circle
    await tapText(t, 'New circle');
    await tapText(t, 'Family circle');
    final amount = find.widgetWithText(TextField, 'Amount');
    if (amount.evaluate().isNotEmpty) {
      await t.ensureVisible(amount.first);
      await t.enterText(amount.first, '200');
      await wait(t, 1.2);
    }
    for (final n in ['Amina', 'Omar', 'Layla', 'Yusuf']) {
      final hint = find.widgetWithText(TextField, 'Add a member name');
      if (hint.evaluate().isNotEmpty) {
        await t.ensureVisible(hint.first);
        await t.enterText(hint.first, n);
        await wait(t, 0.6);
        final add = find.byIcon(Icons.add_rounded);
        if (add.evaluate().isNotEmpty) {
          await t.tap(add.last, warnIfMissed: false);
        }
        await wait(t, 1.0);
      }
    }
    await tapText(t, 'Create circle', after: 3);

    // 4. Circle detail: scroll to show schedule and payments
    final list = find.byType(Scrollable);
    if (list.evaluate().isNotEmpty) {
      await t.drag(list.first, const Offset(0, -400));
      await wait(t, 2);
      await t.drag(list.first, const Offset(0, 400));
      await wait(t, 1);
    }
    await goBack(t);

    // 5. Schedule and Settings tabs
    await tapText(t, 'Schedule', after: 3);
    await tapText(t, 'Settings', after: 3);

    // 6. Paywall from Settings, Restore purchases
    await tapText(t, 'Go Pro, remove ads', after: 3);
    await tapText(t, 'Restore purchases', after: 4);
    await wait(t, 2);
  });
}
