import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';

/// Explains how a savings circle (jamiya / ROSCA) works and how to run one
/// fairly, so first-time organizers feel confident.
class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const steps = [
      ('guide1Title', 'guide1Body', Icons.group_add_rounded),
      ('guide2Title', 'guide2Body', Icons.payments_rounded),
      ('guide3Title', 'guide3Body', Icons.redeem_rounded),
      ('guide4Title', 'guide4Body', Icons.repeat_rounded),
    ];
    const tips = ['tip1', 'tip2', 'tip3', 'tip4'];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('guideTitle'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
          children: [
            Text(context.tr('guideIntro'),
                style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(context.tr('guideExample'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < steps.length; i++) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        child: Icon(steps[i].$3),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.tr(steps[i].$1),
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(context.tr(steps[i].$2)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            Text(context.tr('tipsTitle'),
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final t in tips)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        size: 20, color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(context.tr(t))),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(context.tr('guideDisclaimer'),
                style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
