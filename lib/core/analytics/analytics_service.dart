import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Thin, safe wrapper over Firebase Analytics. Never throws and does nothing
/// until Firebase is ready (tests, or a failed start).
class AnalyticsService {
  static bool ready = false;

  static Future<void> log(String name, [Map<String, Object>? params]) async {
    if (!ready) return;
    try {
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
    } catch (e) {
      debugPrint('Analytics skipped: $e');
    }
  }
}
