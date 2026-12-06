import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics_service.dart';
import '../../core/ads/ad_service.dart';
import '../../core/config/iap_config.dart';
import '../../core/iap/paywall_gate.dart';
import '../../core/iap/pro_service.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/circle.dart';
import '../../core/money.dart';
import '../../core/store/app_store.dart';
import '../onboarding/onboarding_page.dart' show kOnboardDateKey, kOnboardGoalKey;

/// Parses a typed amount, accepting Arabic-Indic digits and separators.
double? parseAmount(String input) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in input.trim().runes) {
    final c = String.fromCharCode(ch);
    final i = arabic.indexOf(c);
    if (i >= 0) {
      b.write(i);
    } else if (c == '٫' || c == ',') {
      b.write(c == ',' ? '' : '.');
    } else if (c == '٬' || c == ' ') {
      continue;
    } else {
      b.write(c);
    }
  }
  return double.tryParse(b.toString());
}

/// Splits pasted text into member names (new lines, commas, semicolons).
List<String> splitNames(String input) => input
    .split(RegExp(r'[\n,;،؛]'))
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();

const List<int> kCircleColors = [
  0xFFD9593D, // terracotta
  0xFF4A2C4A, // plum
  0xFFB26A00, // deep saffron
  0xFF8A4B2D, // clay brown
  0xFF7A3E52, // rosewood
  0xFF5C4A72, // dusk violet
  0xFF9C5A1E, // amber clay
  0xFF6E3B2E, // dark sienna
];

class CircleEditorPage extends ConsumerStatefulWidget {
  const CircleEditorPage({super.key, this.circleId});

  final String? circleId;

  @override
  ConsumerState<CircleEditorPage> createState() => _CircleEditorPageState();
}

class _CircleEditorPageState extends ConsumerState<CircleEditorPage> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _newMember = TextEditingController();
  late String _currency;
  Frequency _frequency = Frequency.monthly;
  DateTime _start = DateTime.now();
  List<Member> _members = [];
  int _color = kCircleColors.first;
  bool _randomize = false;
  bool _locked = false;
  Circle? _existing;

  @override
  void initState() {
    super.initState();
    final app = ref.read(appProvider);
    _currency = app.defaultCurrency;
    final id = widget.circleId;
    if (id != null) {
      final c = app.circleById(id);
      if (c != null) {
        _existing = c;
        _name.text = c.name;
        _amount.text = c.amount == c.amount.roundToDouble()
            ? c.amount.toStringAsFixed(0)
            : c.amount.toString();
        _note.text = c.note;
        _currency = c.currency;
        _frequency = c.frequency;
        _start = parseDateKey(c.startDate);
        _members = [...c.members];
        _color = c.colorValue;
        _locked = c.hasActivity;
      }
    } else {
      _prefillFromOnboarding();
    }
  }

  /// The goal and first date picked in onboarding prefill the first circle.
  Future<void> _prefillFromOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final date = prefs.getString(kOnboardDateKey);
      final goal = prefs.getString(kOnboardGoalKey);
      if (!mounted) return;
      setState(() {
        if (date != null) {
          final d = parseDateKey(date);
          final today = DateTime.now();
          if (!d.isBefore(DateTime(today.year, today.month, today.day))) {
            _start = d;
          }
        }
        if (_name.text.isEmpty) {
          final key = switch (goal) {
            'family' => 'tplFamily',
            'friends' => 'tplFriends',
            'work' => 'tplWork',
            _ => null,
          };
          if (key != null) _name.text = context.tr(key);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    _newMember.dispose();
    super.dispose();
  }

  Future<void> _addMembers() async {
    final names = splitNames(_newMember.text);
    if (names.isEmpty) return;
    if (ProService.limited &&
        _members.length + names.length > IAPConfig.freeMemberLimit) {
      final ok = await openPaywall(context, PaywallReason.members);
      if (!ok || !mounted) return;
    }
    setState(() {
      _members = [
        ..._members,
        for (final n in names) Member(id: '', name: n),
      ];
      _newMember.clear();
    });
  }

  void _applyTemplate(String key, Frequency f) {
    setState(() {
      _name.text = context.tr(key);
      _frequency = f;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _start = picked);
  }

  void _save() {
    final name = _name.text.trim();
    final amount = parseAmount(_amount.text);
    String? error;
    if (name.isEmpty) {
      error = 'errName';
    } else if (amount == null || amount <= 0) {
      error = 'errAmount';
    } else if (_members.length < 2) {
      error = 'errMembers';
    }
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.tr(error))));
      return;
    }
    final ctrl = ref.read(appProvider.notifier);
    var members = _members;
    if (_randomize && !_locked) members = [...members]..shuffle();
    final base = _existing ??
        Circle(id: '', name: name, startDate: dateKey(_start));
    final saved = ctrl.saveCircle(base.copyWith(
      name: name,
      amount: amount ?? 0,
      currency: _currency,
      frequency: _frequency,
      startDate: dateKey(_start),
      members: members,
      note: _note.text.trim(),
      colorValue: _color,
    ));
    ctrl.setCurrency(_currency);
    if (_existing == null) {
      context.pushReplacement('/circle/${saved.id}');
    } else {
      context.pop();
    }
    AnalyticsService.log('circle_saved');
    AdService.maybeShowInterstitial();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final isNew = _existing == null;

    Widget label(String text) => Padding(
          padding: const EdgeInsetsDirectional.only(top: 20, bottom: 8),
          child: Text(text,
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(isNew ? 'newCircle' : 'editCircle')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 32),
          children: [
            if (isNew) ...[
              label(context.tr('quickStart')),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.family_restroom_rounded, size: 18),
                    label: Text(context.tr('tplFamily')),
                    onPressed: () =>
                        _applyTemplate('tplFamily', Frequency.monthly),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.diversity_3_rounded, size: 18),
                    label: Text(context.tr('tplFriends')),
                    onPressed: () =>
                        _applyTemplate('tplFriends', Frequency.monthly),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.work_outline_rounded, size: 18),
                    label: Text(context.tr('tplWork')),
                    onPressed: () =>
                        _applyTemplate('tplWork', Frequency.monthly),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.savings_outlined, size: 18),
                    label: Text(context.tr('tplWeekly')),
                    onPressed: () =>
                        _applyTemplate('tplWeekly', Frequency.weekly),
                  ),
                ],
              ),
            ],
            label(context.tr('circleName')),
            TextField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(hintText: context.tr('circleNameHint')),
            ),
            label(context.tr('contributionLabel')),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        hintText: context.tr('amountHint')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency,
                    isExpanded: true,
                    items: [
                      for (final c in kCurrencies)
                        DropdownMenuItem(
                            value: c.code,
                            child: Text(c.code,
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _currency = v ?? _currency),
                  ),
                ),
              ],
            ),
            label(context.tr('frequencyLabel')),
            SegmentedButton<Frequency>(
              segments: [
                for (final f in Frequency.values)
                  ButtonSegment(
                      value: f, label: Text(context.tr('freq_${f.name}'))),
              ],
              selected: {_frequency},
              onSelectionChanged: (v) => setState(() => _frequency = v.first),
            ),
            label(context.tr('startDateLabel')),
            OutlinedButton.icon(
              onPressed: _pickDate,
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  alignment: AlignmentDirectional.centerStart),
              icon: const Icon(Icons.event_rounded),
              label: Text(formatDate(dateKey(_start), lang)),
            ),
            label(context.tr('membersLabel', {'n': '${_members.length}'})),
            if (_locked)
              Card(
                color: theme.colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(context.tr('membersLocked')),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newMember,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addMembers(),
                      decoration:
                          InputDecoration(hintText: context.tr('addMemberHint')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: context.tr('add'),
                    onPressed: _addMembers,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(context.tr('addMemberTip'),
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 8),
            for (var i = 0; i < _members.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(_members[i].name),
                trailing: _locked
                    ? null
                    : IconButton(
                        tooltip: context.tr('delete'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _members = [
                              for (var j = 0; j < _members.length; j++)
                                if (j != i) _members[j],
                            ]),
                      ),
              ),
            if (!_locked) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('randomDraw')),
                subtitle: Text(context.tr('randomDrawSub')),
                value: _randomize,
                onChanged: (v) => setState(() => _randomize = v),
              ),
            ],
            label(context.tr('colorLabel')),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in kCircleColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _color == c
                              ? theme.colorScheme.onSurface
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label(context.tr('noteLabel')),
            TextField(
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(hintText: context.tr('noteHint')),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: Text(context.tr(isNew ? 'createCircle' : 'save')),
            ),
          ],
        ),
      ),
    );
  }
}
