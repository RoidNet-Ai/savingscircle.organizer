import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ad_service.dart';
import 'core/reminders.dart';
import 'core/store/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  // Consent, then ads. Not awaited so the first frame is never delayed.
  AdService.start();

  runApp(ProviderScope(
    overrides: [initialStateProvider.overrideWithValue(initial)],
    child: const SavingsCircleApp(),
  ));
}
