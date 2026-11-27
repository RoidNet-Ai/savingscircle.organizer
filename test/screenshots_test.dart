import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savings_circle/core/l10n/strings.dart';
import 'package:savings_circle/core/store/app_store.dart';
import 'package:savings_circle/core/theme/app_theme.dart';
import 'package:savings_circle/features/calendar/schedule_page.dart';
import 'package:savings_circle/features/circles/circle_detail_page.dart';
import 'package:savings_circle/features/guide/guide_page.dart';
import 'package:savings_circle/features/home/home_page.dart';
import 'package:savings_circle/features/settings/settings_page.dart';
import 'package:material_ui/material_ui.dart';

import 'seed.dart';

/// Generates store-ready in-app screenshots (golden PNGs) for both locales.
/// Only runs when GENERATE_SCREENSHOTS=1 (screenshots workflow); skipped in CI.
///
/// Run locally:
///   GENERATE_SCREENSHOTS=1 flutter test test/screenshots_test.dart --update-goldens
void main() {
  if (Platform.environment['GENERATE_SCREENSHOTS'] != '1') {
    test('screenshots skipped (set GENERATE_SCREENSHOTS=1)', () {});
    return;
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (call) async => <String, dynamic>{
        'appName': 'Savings Circle',
        'packageName': 'com.roidnet.savingscircle.organizer',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
    // Real fonts so goldens show actual typography (incl. Arabic).
    for (final f in [
      'Almarai-Regular.ttf',
      'Almarai-Bold.ttf',
      'Almarai-ExtraBold.ttf',
      'Almarai-Light.ttf',
    ]) {
      final data = File('assets/fonts/almarai/$f').readAsBytesSync();
      final loader = FontLoader('Almarai')
        ..addFont(Future.value(ByteData.view(data.buffer)));
      await loader.load();
    }
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      final icons = File(
              '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
          .readAsBytesSync();
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.view(icons.buffer)));
      await loader.load();
    }
  });

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget page, {
    required bool arabic,
    bool membersTab = false,
    double scroll = 0,
  }) async {
    // Phone logical size 390x844 dp at 3x so UI text is large in store frames.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialStateProvider.overrideWithValue(seedState(arabic: arabic, extra: true)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(arabic ? 'ar' : 'en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: appTheme(Brightness.light,
              Color(seedState(arabic: arabic, extra: true).accentColor),
              arabic: arabic),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (membersTab) {
      await tester.tap(find.text(Strings(arabic ? 'ar' : 'en').t('tabMembers')));
      await tester.pumpAndSettle();
    }
    if (scroll > 0) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -scroll));
      await tester.pumpAndSettle();
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_${arabic ? 'ar' : 'en'}.png'));
  }

  group('screenshots', () {
    for (final arabic in [false, true]) {
      testWidgets('home ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'home', const HomePage(), arabic: arabic));
      testWidgets('detail ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'detail', const CircleDetailPage(circleId: 'c1'),
              arabic: arabic));
      testWidgets('members ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'members', const CircleDetailPage(circleId: 'c3'),
              arabic: arabic, membersTab: true));
      testWidgets('reminders ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'reminders', const SettingsPage(),
              arabic: arabic, scroll: 650));
      testWidgets('schedule ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'schedule', const SchedulePage(), arabic: arabic));
      testWidgets('guide ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'guide', const GuidePage(), arabic: arabic));
      testWidgets('settings ${arabic ? "AR" : "EN"}',
          (t) => shot(t, 'settings', const SettingsPage(), arabic: arabic));
    }
  });
}
