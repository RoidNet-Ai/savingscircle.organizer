import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/iap/paywall_gate.dart';
import '../../core/iap/pro_service.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/circle.dart' show dateKey;
import '../../core/money.dart';

const String kOnboardedKey = 'onboarded';
const String kOnboardGoalKey = 'onb_goal';
const String kOnboardDateKey = 'onb_date';

/// Four short screens: value, goal, first date, how it stays clear. The goal
/// and date prefill the first circle. Ends on the paywall when purchases are on.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;
  String? _goal;
  DateTime? _date;

  static const _pages = 4;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kOnboardedKey, true);
      if (_goal != null) await prefs.setString(kOnboardGoalKey, _goal!);
      final d = _date;
      if (d != null) {
        await prefs.setString(kOnboardDateKey, dateKey(d));
      }
    } catch (e) {
      debugPrint('Onboarding save skipped: $e');
    }
    if (!mounted) return;
    if (ProService.limited) {
      await openPaywall(context, PaywallReason.onboarding);
      if (!mounted) return;
    }
    context.go('/home');
  }

  void _next() {
    if (_page >= _pages - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Widget _frame(BuildContext context,
      {required IconData icon,
      required String title,
      String? body,
      Widget? child}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ListView(
        children: [
          const SizedBox(height: 32),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                  color: scheme.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon, size: 48, color: scheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(height: 24),
          Text(title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          if (body != null) ...[
            const SizedBox(height: 12),
            Text(body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          if (child != null) ...[const SizedBox(height: 24), child],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final last = _page == _pages - 1;
    const goals = {
      'family': 'goalFamily',
      'friends': 'goalFriends',
      'work': 'goalWork',
      'community': 'goalCommunity',
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(context.tr('onbSkip')),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _frame(context,
                      icon: Icons.groups_rounded,
                      title: context.tr('onbWelcomeTitle'),
                      body: context.tr('onbWelcomeBody')),
                  _frame(
                    context,
                    icon: Icons.flag_rounded,
                    title: context.tr('onbGoalTitle'),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final e in goals.entries)
                          ChoiceChip(
                            label: Text(context.tr(e.value)),
                            selected: _goal == e.key,
                            onSelected: (_) => setState(() => _goal = e.key),
                          ),
                      ],
                    ),
                  ),
                  _frame(
                    context,
                    icon: Icons.event_rounded,
                    title: context.tr('onbDateTitle'),
                    body: context.tr('onbDateBody'),
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_month_rounded),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52)),
                      label: Text(_date == null
                          ? context.tr('onbPickDate')
                          : formatDate(dateKey(_date!), lang)),
                    ),
                  ),
                  _frame(context,
                      icon: Icons.fact_check_rounded,
                      title: context.tr('onbHowTitle'),
                      body: context.tr('onbHowBody')),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages; i++)
                  Container(
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54)),
                child: Text(last
                    ? context.tr('onbStart')
                    : context.tr('onbNext')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
