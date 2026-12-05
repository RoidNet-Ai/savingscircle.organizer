import '../analytics/analytics_service.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'pro_service.dart';

/// Why the paywall opened. Picks the one-line reason shown at the top.
enum PaywallReason { onboarding, circles, members, export, reminders, welcome }

/// Opens the paywall and returns true when the user is Pro afterwards. When
/// the user closes the first paywall, the one-time welcome offer follows.
Future<bool> openPaywall(BuildContext context, PaywallReason reason) async {
  AnalyticsService.log('paywall_open', {'reason': reason.name});
  await context.push<void>('/paywall', extra: reason);
  if (!context.mounted) return ProService.isPro.value;
  if (!ProService.isPro.value && await ProService.welcomeAvailable()) {
    await ProService.markWelcomeShown();
    if (!context.mounted) return ProService.isPro.value;
    await context.push<void>('/paywall', extra: PaywallReason.welcome);
  }
  return ProService.isPro.value;
}

/// Runs [action] if the feature is free for this user, or after a purchase.
Future<void> requirePro(
  BuildContext context,
  PaywallReason reason,
  void Function() action,
) async {
  if (!ProService.limited) {
    action();
    return;
  }
  final ok = await openPaywall(context, reason);
  if (ok && context.mounted) action();
}
