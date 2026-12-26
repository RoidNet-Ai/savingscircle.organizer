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
      for (final spec in {
      'Nunito': ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'],
      'Tajawal': ['Regular', 'Medium', 'Bold'],
      'Cairo': ['Regular', 'Medium', 'SemiBold', 'Bold'],
    }.entries) {
      final l = FontLoader(spec.key);
      for (final w in spec.value) {
        final data = File(
          'assets/fonts/${spec.key.toLowerCase()}/${spec.key}-$w.ttf',
        ).readAsBytesSync();
        l.addFont(Future.value(ByteData.view(data.buffer)));
      }
      await l.load();
    }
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
    required String lang,
    bool membersTab = false,
    double scroll = 0,
    AppState? state,
  }) async {
    // Phone logical size 390x844 dp at 3x so UI text is large in store frames.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialStateProvider.overrideWithValue(
              state ?? seedState(lang: lang, extra: true)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(lang),
          supportedLocales: const [
            Locale('en'),
            Locale('ar'),
            Locale('fr'),
            Locale('es'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: appTheme(Brightness.light,
              Color(seedState(lang: lang, extra: true).accentColor),
              arabic: lang == 'ar'),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (membersTab) {
      await tester.tap(find.text(Strings(lang).t('tabMembers')));
      await tester.pumpAndSettle();
    }
    if (scroll > 0) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -scroll));
      await tester.pumpAndSettle();
    }
    // test/goldens/ is gitignored: the captures are build output, not source,
    // so a fresh clone has no set to compare against. This used to fail with
    // "Could not be compared against non-existent file", which reads as a
    // broken app and is not one.
    final golden = File('goldens/${name}_$lang.png');
    if (!golden.existsSync()) {
      markTestSkipped(
          'no committed golden set at goldens - test/goldens is gitignored; '
          'run with --update-goldens to create it');
      return;
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(golden.path));
  }

  group('screenshots', () {
    for (final lang in ['en', 'ar', 'fr', 'es']) {
      testWidgets('home ${lang.toUpperCase()}',
          (t) => shot(t, 'home', const HomePage(), lang: lang));
      testWidgets('detail ${lang.toUpperCase()}',
          (t) => shot(t, 'detail', const CircleDetailPage(circleId: 'c1'),
              lang: lang));
      testWidgets('members ${lang.toUpperCase()}',
          (t) => shot(t, 'members', const CircleDetailPage(circleId: 'c3'),
              lang: lang, membersTab: true));
      testWidgets('reminders ${lang.toUpperCase()}',
          (t) => shot(t, 'reminders', const SettingsPage(),
              lang: lang, scroll: 420));
      testWidgets('schedule ${lang.toUpperCase()}',
          (t) => shot(t, 'schedule', const SchedulePage(), lang: lang));
      testWidgets(
          'home empty ${lang.toUpperCase()}',
          (t) => shot(t, 'home_empty', const HomePage(),
              lang: lang, state: const AppState()));
      testWidgets(
          'schedule empty ${lang.toUpperCase()}',
          (t) => shot(t, 'schedule_empty', const SchedulePage(),
              lang: lang, state: const AppState()));
      testWidgets('guide ${lang.toUpperCase()}',
          (t) => shot(t, 'guide', const GuidePage(), lang: lang));
      testWidgets('settings ${lang.toUpperCase()}',
          (t) => shot(t, 'settings', const SettingsPage(), lang: lang));
    }
  });
}
