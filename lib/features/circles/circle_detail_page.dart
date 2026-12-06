import '../home/circle_wheel.dart';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/iap/paywall_gate.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/circle.dart';
import '../../core/money.dart';
import '../../core/share_text.dart';
import '../../core/store/app_store.dart';
import 'circle_widgets.dart';

void _share(BuildContext context, String text) {
  final box = context.findRenderObject() as RenderBox?;
  SharePlus.instance.share(ShareParams(
    text: text,
    sharePositionOrigin:
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

class CircleDetailPage extends ConsumerWidget {
  const CircleDetailPage({super.key, required this.circleId});

  final String circleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final circle = ref.watch(appProvider).circleById(circleId);
    final lang = Localizations.localeOf(context).languageCode;
    if (circle == null) {
      final theme = Theme.of(context);
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off_rounded,
                    size: 64, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(height: 16),
                Text(context.tr('notFound'),
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(context.tr('back')),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(circle.name, overflow: TextOverflow.ellipsis),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                switch (v) {
                  case 'edit':
                    context.push('/circle/${circle.id}/edit');
                  case 'schedule':
                    _share(context, ShareText.schedule(circle, lang));
                  case 'csv':
                    requirePro(context, PaywallReason.export,
                        () => _share(context, ShareText.csv(circle, lang)));
                  case 'draw':
                    _share(context, ShareText.draw(circle, lang));
                  case 'delete':
                    final ok = await _confirmDelete(context);
                    if (ok && context.mounted) {
                      ref.read(appProvider.notifier).deleteCircle(circle.id);
                      context.pop();
                    }
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                    value: 'edit', child: Text(context.tr('editCircle'))),
                PopupMenuItem(
                    value: 'schedule',
                    child: Text(context.tr('shareSchedule'))),
                PopupMenuItem(
                    value: 'csv', child: Text(context.tr('exportCsv'))),
                if (circle.drawSeed != 0)
                  PopupMenuItem(
                      value: 'draw', child: Text(context.tr('shareDraw'))),
                PopupMenuItem(
                    value: 'delete', child: Text(context.tr('delete'))),
              ],
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: context.tr('tabRounds')),
              Tab(text: context.tr('tabMembers')),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _RoundsTab(circle: circle),
              _MembersTab(circle: circle),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('deleteCircleTitle')),
        content: Text(context.tr('deleteCircleBody')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('delete'))),
        ],
      ),
    );
    return ok ?? false;
  }
}

class _RoundsTab extends ConsumerWidget {
  const _RoundsTab({required this.circle});

  final Circle circle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final c = circle;
    final today = DateTime.now();
    final current = c.currentRound;
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                          label: context.tr('potLabel'),
                          value: formatMoneyCompact(c.pot, c.currency, lang)),
                    ),
                    Expanded(
                      child: _Stat(
                          label: context.tr('contributionLabel'),
                          value:
                              formatMoneyCompact(c.amount, c.currency, lang)),
                    ),
                    Expanded(
                      child: _Stat(
                          label: context.tr('frequencyLabel'),
                          value: context.tr('freq_${c.frequency.name}')),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                      value: c.progress, minHeight: 8),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('progressLine', {
                    'done': '${c.payouts.length}',
                    'total': '${c.rounds}',
                  }),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (c.note.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(c.note, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var r = 0; r < c.rounds; r++) ...[
          _RoundCard(
            key: ValueKey('${c.id}-$r'),
            circle: c,
            round: r,
            isCurrent: r == current,
            today: today,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(value,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _RoundCard extends ConsumerWidget {
  const _RoundCard({
    super.key,
    required this.circle,
    required this.round,
    required this.isCurrent,
    required this.today,
  });

  final Circle circle;
  final int round;
  final bool isCurrent;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final ctrl = ref.read(appProvider.notifier);
    final c = circle;
    final paidOut = c.isPaidOut(round);
    final recipient = c.recipient(round);
    final dueText = formatDate(dateKey(c.dueDate(round)), lang);

    Widget status;
    if (paidOut) {
      status = StatusPill(
          text: context.tr('statusPaidOut'), color: const Color(0xFF2E7D32));
    } else if (isCurrent) {
      status = duePill(context, c, round, today);
    } else {
      status = StatusPill(
          text: context.tr('statusUpcoming'),
          color: theme.colorScheme.onSurfaceVariant);
    }

    return Card(
      color: isCurrent ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35) : null,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isCurrent,
          tilePadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 4),
          childrenPadding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 12),
          leading: CircleAvatar(
            backgroundColor:
                paidOut ? const Color(0xFF2E7D32) : theme.colorScheme.primary,
            foregroundColor:
                paidOut ? Colors.white : theme.colorScheme.onPrimary,
            child: paidOut
                ? const Icon(Icons.check_rounded)
                : Text('${round + 1}'),
          ),
          title: Text(recipient.name,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '$dueText · ${context.tr('collectedOf', {
                    'paid': '${c.paidCount(round)}',
                    'total': '${c.members.length}'
                  })}'),
          trailing: status,
          children: [
            for (final m in c.members)
              CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: c.isPaid(round, m.id),
                onChanged: (_) => ctrl.togglePaid(c.id, round, m.id),
                title: Text(m.name),
                secondary: m.id == recipient.id
                    ? Icon(Icons.redeem_rounded,
                        color: theme.colorScheme.primary, size: 20)
                    : null,
              ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => ctrl.setAllPaid(
                        c.id, round, !c.roundComplete(round)),
                    icon: Icon(c.roundComplete(round)
                        ? Icons.remove_done_rounded
                        : Icons.done_all_rounded),
                    label: Text(context.tr(c.roundComplete(round)
                        ? 'clearAll'
                        : 'markAllPaid')),
                  ),
                  if (c.unpaid(round).isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () =>
                          _share(context, ShareText.reminder(c, round, lang)),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: Text(context.tr('remindUnpaid')),
                    ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _share(context, ShareText.round(c, round, lang)),
                    icon: const Icon(Icons.share_outlined),
                    label: Text(context.tr('shareRound')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: paidOut
                  ? OutlinedButton.icon(
                      onPressed: () => ctrl.togglePayout(c.id, round),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      icon: const Icon(Icons.undo_rounded),
                      label: Text(context.tr('undoPayout')),
                    )
                  : FilledButton.icon(
                      onPressed: () => ctrl.togglePayout(c.id, round),
                      icon: const Icon(Icons.redeem_rounded),
                      label: Text(context.tr('markPaidOut', {
                        'name': recipient.name,
                        'pot': formatMoneyCompact(c.pot, c.currency, lang),
                      })),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Spin-and-reveal draw: the wheel spins, lands on the first receiver,
/// then the drawn order is committed with its fairness seed.
Future<void> _spinDraw(BuildContext context, WidgetRef ref, Circle c) async {
  final seed = await showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SpinDrawDialog(circle: c),
  );
  if (seed == null) return;
  ref.read(appProvider.notifier).shuffleOrder(c.id, seed: seed);
}

class _SpinDrawDialog extends StatefulWidget {
  const _SpinDrawDialog({required this.circle});
  final Circle circle;

  @override
  State<_SpinDrawDialog> createState() => _SpinDrawDialogState();
}

class _SpinDrawDialogState extends State<_SpinDrawDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _turn;
  late final int _seed;

  @override
  void initState() {
    super.initState();
    _seed = Random().nextInt(2147483646) + 1;
    final n = widget.circle.members.length;
    // Land on the segment that the seeded shuffle puts first.
    final drawn = [...widget.circle.members]..shuffle(Random(_seed));
    final target = drawn.isEmpty
        ? -1
        : widget.circle.members.indexWhere((m) => m.id == drawn.first.id);
    // Rotation that brings [target]'s segment center to the top pointer.
    final landing = target < 0
        ? 0.0
        : -(target + 0.5) * 2 * pi / max(n, 1);
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _turn = Tween<double>(begin: 0, end: 6 * 2 * pi + landing).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
    _ctrl.forward().whenComplete(() {
      if (mounted) Navigator.of(context).pop(_seed);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr('drawOrder'),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            AnimatedBuilder(
              animation: _turn,
              builder: (_, _) => CircleWheel(
                circle: widget.circle,
                round: 0,
                size: 220,
                rotation: _turn.value,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MembersTab extends ConsumerWidget {
  const _MembersTab({required this.circle});

  final Circle circle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final ctrl = ref.read(appProvider.notifier);
    final c = circle;
    final canReorder = !c.hasActivity;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(canReorder ? 'orderTipEditable' : 'orderTipLocked'),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              if (canReorder)
                TextButton.icon(
                  onPressed: () => _spinDraw(context, ref, c),
                  icon: const Icon(Icons.casino_outlined),
                  label: Text(context.tr('drawOrder')),
                ),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
            buildDefaultDragHandles: canReorder,
            itemCount: c.members.length,
            onReorderItem: (a, b) => ctrl.reorder(c.id, a, b),
            itemBuilder: (context, i) {
              final m = c.members[i];
              return ListTile(
                key: ValueKey(m.id),
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(m.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${context.tr('receivesOn', {'date': formatDate(dateKey(c.dueDate(i)), lang)})}\n${context.tr('paidSoFar', {'amount': formatMoneyCompact(c.totalPaidBy(m.id), c.currency, lang)})}',
                ),
                isThreeLine: true,
                onTap: () => _editMember(context, ref, c, m),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _editMember(
      BuildContext context, WidgetRef ref, Circle c, Member m) async {
    final name = TextEditingController(text: m.name);
    final phone = TextEditingController(text: m.phone);
    final note = TextEditingController(text: m.payoutNote);
    final lang = Localizations.localeOf(context).languageCode;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('editMember')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(hintText: context.tr('memberName')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration:
                  InputDecoration(hintText: context.tr('memberPhone')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: InputDecoration(hintText: context.tr('memberNote')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => requirePro(
                  context,
                  PaywallReason.export,
                  () => _share(context, ShareText.statement(c, m, lang))),
              child: Text(context.tr('shareStatement'))),
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('save'))),
        ],
      ),
    );
    if (saved == true && name.text.trim().isNotEmpty) {
      ref
          .read(appProvider.notifier)
          .renameMember(c.id, m.id, name.text.trim(), phone.text.trim(),
              payoutNote: note.text.trim());
    }
    name.dispose();
    phone.dispose();
    note.dispose();
  }
}

/// Copies [text] to the clipboard and confirms with a snackbar.
Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('copied'))));
  }
}
