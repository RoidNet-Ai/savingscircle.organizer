import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/update/app_update_service.dart';
import '../../core/config/iap_config.dart';
import '../../core/iap/paywall_gate.dart';
import '../../core/iap/pro_service.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/circle.dart';
import '../../core/money.dart';
import '../../core/store/app_store.dart';
import '../circles/circle_widgets.dart';
import 'circle_wheel.dart';

/// Opens the editor. A free user with one circle sees the paywall first.
Future<void> _newCircle(BuildContext context, int count) async {
  if (count >= IAPConfig.freeCircleLimit && ProService.limited) {
    final ok = await openPaywall(context, PaywallReason.circles);
    if (!ok || !context.mounted) return;
  }
  context.push('/circle/new');
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppUpdateService.instance.checkOnce(context);
    final app = ref.watch(appProvider);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final today = DateTime.now();
    final active = app.circles.where((c) => !c.finished).toList();
    final done = app.circles.where((c) => c.finished).toList();
    final owed = outstandingByCurrency(app);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tabCircles')),
        actions: [
          IconButton(
            tooltip: context.tr('guideTitle'),
            icon: const Icon(Icons.lightbulb_outline_rounded),
            onPressed: () => context.push('/guide'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newCircle(context, app.circles.length),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('newCircle')),
      ),
      body: SafeArea(
        child: app.circles.isEmpty
            ? _EmptyState()
            : ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
                children: [
                  _SummaryCard(
                    activeCount: active.length,
                    owed: owed,
                    lang: lang,
                  ),
                  _LateCard(circles: active, today: today),
                  const SizedBox(height: 16),
                  for (final c in active) ...[
                    _CircleCard(circle: c, today: today, lang: lang),
                    const SizedBox(height: 12),
                  ],
                  if (done.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(context.tr('completedCircles'),
                          style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ),
                    for (final c in done) ...[
                      _CircleCard(circle: c, today: today, lang: lang),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.activeCount, required this.owed, required this.lang});

  final int activeCount;
  final Map<String, double> owed;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final owedText = owed.isEmpty
        ? context.tr('allCollected')
        : owed.entries
            .map((e) => formatMoneyCompact(e.value, e.key, lang))
            .join(' · ');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            scheme.brightness == Brightness.light
                ? Color.lerp(scheme.primary, Colors.black, 0.22)!
                : scheme.primary,
          ],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('toCollectNow'),
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: scheme.onPrimary)),
          const SizedBox(height: 6),
          Text(owedText,
              style: theme.textTheme.headlineSmall?.copyWith(
                  color: scheme.onPrimary, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(context.tr('activeCircles', {'n': '$activeCount'}),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onPrimary)),
        ],
      ),
    );
  }
}

/// Overdue contributions across active circles, for the organizer.
class _LateCard extends StatelessWidget {
  const _LateCard({required this.circles, required this.today});

  final List<Circle> circles;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final lines = <String>[];
    for (final c in circles) {
      final late = c.lateEntries(today);
      if (late.isEmpty) continue;
      final names = {for (final e in late) e.member.name}.join(', ');
      lines.add(context.tr('lateLine', {'circle': c.name, 'names': names}));
    }
    if (lines.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.warning_amber_rounded,
                  color: scheme.onErrorContainer, size: 20),
              const SizedBox(width: 8),
              Text(context.tr('lateTitle'),
                  style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 6),
            for (final l in lines.take(4))
              Text(l,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onErrorContainer)),
          ],
        ),
      ),
    );
  }
}

class _CircleCard extends ConsumerWidget {
  const _CircleCard(
      {required this.circle, required this.today, required this.lang});

  final Circle circle;
  final DateTime today;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = circle;
    final finished = c.finished;
    final round = c.rounds == 0
        ? 0
        : (c.currentRound >= c.rounds ? c.rounds - 1 : c.currentRound);
    final hasRounds = c.rounds > 0;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/circle/${c.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatarMark(circle: c),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        Text(
                          '${formatMoneyCompact(c.amount, c.currency, lang)} · ${context.tr('freq_${c.frequency.name}')} · ${context.tr('membersCount', {'n': '${c.members.length}'})}',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (finished)
                    StatusPill(
                        text: context.tr('statusFinished'),
                        color: const Color(0xFF2E7D32))
                  else if (hasRounds)
                    duePill(context, c, round, today),
                ],
              ),
              const SizedBox(height: 14),
              if (hasRounds && !finished) ...[
                Row(
                  children: [
                    Icon(Icons.redeem_rounded,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        context.tr('receivesNow', {
                          'name': c.recipient(round).name,
                          'pot': formatMoneyCompact(c.pot, c.currency, lang),
                        }),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (hasRounds) ...[
                const SizedBox(height: 4),
                Center(
                  child: CircleWheel(
                    circle: c,
                    round: round,
                    size: 168,
                    onMarkPaid: finished
                        ? null
                        : (memberId) => ref
                            .read(appProvider.notifier)
                            .togglePaid(c.id, round, memberId),
                  ),
                ),
              ] else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: c.progress,
                    minHeight: 8,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                finished
                    ? context.tr('allRoundsDone', {'n': '${c.rounds}'})
                    : hasRounds
                        ? '${context.tr('roundOf', {
                            'n': '${round + 1}',
                            'total': '${c.rounds}'
                          })} · ${context.tr('collectedOf', {
                            'paid': '${c.paidCount(round)}',
                            'total': '${c.members.length}'
                          })}'
                        : context.tr('noMembersYet'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Vertically centered on tall screens, still scrollable on short ones.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 96),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(minHeight: constraints.maxHeight - 128),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
        Center(
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.groups_rounded,
                size: 56, color: theme.colorScheme.primary),
          ),
        ),
        const SizedBox(height: 20),
        Text(context.tr('emptyTitle'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(context.tr('emptyBody'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => context.push('/circle/new'),
          icon: const Icon(Icons.add_rounded),
          label: Text(context.tr('createFirstCircle')),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.push('/guide'),
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.lightbulb_outline_rounded),
          label: Text(context.tr('howItWorks')),
        ),
            ],
          ),
        ),
      ),
    );
  }
}
