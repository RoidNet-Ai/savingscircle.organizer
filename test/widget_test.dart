import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:savings_circle/core/store/app_store.dart';
import 'package:savings_circle/features/calendar/schedule_page.dart';
import 'package:savings_circle/features/circles/circle_detail_page.dart';
import 'package:savings_circle/features/circles/circle_editor_page.dart';
import 'package:savings_circle/features/guide/guide_page.dart';
import 'package:savings_circle/features/home/home_page.dart';
import 'package:savings_circle/features/settings/settings_page.dart';

import 'seed.dart';

Widget wrap(Widget child, {bool arabic = false, AppState? state}) {
  return ProviderScope(
    overrides: [
      initialStateProvider
          .overrideWithValue(state ?? seedState(arabic: arabic)),
    ],
    child: MaterialApp(
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
        Locale('fr'),
        Locale('es'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    ),
  );
}

void tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 4200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('home lists seeded circles (EN)', (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const HomePage()));
    await tester.pumpAndSettle();
    expect(find.text('Family circle'), findsOneWidget);
    expect(find.text('Coworkers circle'), findsOneWidget);
    expect(find.textContaining('receives'), findsWidgets);
  });

  testWidgets('home lists seeded circles (AR)', (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const HomePage(), arabic: true));
    await tester.pumpAndSettle();
    expect(find.text('جمعية العائلة'), findsOneWidget);
  });

  // The defect this guards: the payout date on the Arabic circle screen came
  // back in Arabic-Indic digits while every amount beside it was Latin.
  testWidgets('an Arabic screen shows dates and amounts in Latin digits',
      (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const CircleDetailPage(circleId: 'c1'), arabic: true));
    await tester.pumpAndSettle();
    final arabicDigits = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');
    final texts = tester.widgetList<Text>(find.byType(Text));
    expect(texts, isNotEmpty);
    for (final t in texts) {
      final body = t.data ?? t.textSpan?.toPlainText() ?? '';
      expect(arabicDigits.hasMatch(body), isFalse, reason: body);
    }
  });

  testWidgets('home shows empty state without circles', (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const HomePage(), state: const AppState()));
    await tester.pumpAndSettle();
    expect(find.text('Create your first circle'), findsOneWidget);
  });

  testWidgets('detail shows rounds and lets you tick a payment',
      (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const CircleDetailPage(circleId: 'c1')));
    await tester.pumpAndSettle();
    expect(find.text('Rounds'), findsOneWidget);
    expect(find.text('Members'), findsOneWidget);
    // Current round (4th) is expanded: Noor (index 5) has not paid yet.
    final tile = find.widgetWithText(CheckboxListTile, 'Noor');
    expect(tile, findsOneWidget);
    expect(tester.widget<CheckboxListTile>(tile).value, isFalse);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(tile).value, isTrue);
  });

  testWidgets('schedule lists current rounds', (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const SchedulePage()));
    await tester.pumpAndSettle();
    expect(find.text('Family circle'), findsOneWidget);
    expect(find.text('Friends circle'), findsOneWidget);
  });

  testWidgets('editor validates before saving', (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const CircleEditorPage()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create circle'));
    await tester.tap(find.text('Create circle'));
    await tester.pump();
    expect(find.text('Please enter a circle name'), findsOneWidget);
  });

  testWidgets('guide and settings render', (tester) async {
    tall(tester);
    await tester.pumpWidget(wrap(const GuidePage()));
    await tester.pumpAndSettle();
    expect(find.text('How it works'), findsWidgets);
    await tester.pumpWidget(wrap(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
  });
}
