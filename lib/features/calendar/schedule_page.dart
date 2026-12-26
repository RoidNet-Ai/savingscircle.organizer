import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/money.dart';
import '../../core/store/app_store.dart';
import '../circles/circle_widgets.dart';
import '../../core/format.dart';

/// Upcoming collections and payouts across every circle, soonest first.
class SchedulePage extends ConsumerWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final today = DateTime.now();
    final items = upcomingRounds(app);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tabSchedule'))),
      body: SafeArea(
        child: items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.event_available_rounded,
                          size: 64, color: theme.colorScheme.primary),
                      const SizedBox(height: 16),
                      Text(context.tr('scheduleEmpty'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => context.push('/circle/new'),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(context.tr('newCircle')),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final u = items[i];
                  final c = u.circle;
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/circle/${c.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            _DateBadge(date: u.due, lang: lang),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.name,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 2),
                                  Text(
                                    context.tr('receivesNow', {
                                      'name': c.recipient(u.round).name,
                                      'pot': formatMoneyCompact(
                                          c.pot, c.currency, lang),
                                    }),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    context.tr('collectedOf', {
                                      'paid': '${c.paidCount(u.round)}',
                                      'total': '${c.members.length}',
                                    }),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme
                                            .colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            duePill(context, c, u.round, today),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date, required this.lang});

  final DateTime date;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final month = formatSkeleton(date, numberLocale(lang), 'MMM');
    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text('${date.day}',
              style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onPrimaryContainer)),
          Text(month,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
        ],
      ),
    );
  }
}
