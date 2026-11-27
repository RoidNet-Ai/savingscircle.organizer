import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ad_service.dart';
import 'core/firebase/firebase_boot.dart';
import 'core/iap/pro_service.dart';
import 'core/reminders.dart';
import 'core/store/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase (Crashlytics + Analytics) starts in the background.
  FirebaseBoot.start();

  final initial = await loadInitialState();

  // Smart review prompt: 3rd open, 3 s after launch.
  try {
    final prefs = await SharedPreferences.getInstance();
    final opens = (prefs.getInt('open_count') ?? 0) + 1;
    await prefs.setInt('open_count', opens);
    if (opens == 3) {
      Future.delayed(const Duration(seconds: 3), () async {
        final r = InAppReview.instance;
        if (await r.isAvailable()) await r.requestReview();
      });
    }
  } catch (e) {
    debugPrint('Review prompt skipped: $e');
  }

  // Re-arm reminders on launch (the system clears them on reboot).
  if (initial.remindersOn) Reminders.sync(initial);

  // Pro state first (cached, so it is instant), then consent and ads. Ads are
  // skipped for Pro users. Not awaited: the first frame is never delayed.
  ProService.init().then((_) => AdService.start());

  runApp(ProviderScope(
    overrides: [initialStateProvider.overrideWithValue(initial)],
    child: const SavingsCircleApp(),
  ));
}
