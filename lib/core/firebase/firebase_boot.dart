import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../analytics/analytics_service.dart';
import 'firebase_options.dart';

/// Starts Firebase, Crashlytics and Analytics. Never blocks or crashes the app.
class FirebaseBoot {
  static Future<void> start() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode);
      AnalyticsService.ready = true;
      await AnalyticsService.log('app_open_boot');
    } catch (e) {
      debugPrint('Firebase start skipped: $e');
    }
  }
}
