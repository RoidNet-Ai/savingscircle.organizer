import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a store rating through the official in-app review API
/// (Play In-App Review, Apple StoreKit), once, after a clear success moment.
///
/// Rules: never on first launch, never before the user has finished a few
/// real tasks, no sentiment filter, no incentive, no custom rating wording.
/// The OS decides whether the dialog is actually shown.
class ReviewPrompt {
  ReviewPrompt._();

  static const _askedKey = 'review_asked';
  static const _successKey = 'review_success_count';
  static const _opensKey = 'open_count';
  static const int _neededSuccesses = 3;
  static const int _neededOpens = 3;

  /// Call after the user completes something worthwhile.
  static Future<void> afterSuccess() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_askedKey) ?? false) return;
      final n = (prefs.getInt(_successKey) ?? 0) + 1;
      await prefs.setInt(_successKey, n);
      if (n < _neededSuccesses) return;
      if ((prefs.getInt(_opensKey) ?? 0) < _neededOpens) return;
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await prefs.setBool(_askedKey, true);
      await review.requestReview();
    } catch (e) {
      debugPrint('Review prompt skipped: $e');
    }
  }
}
