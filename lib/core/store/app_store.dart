import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../models/circle.dart';
import '../theme/app_theme.dart';
import '../reminders.dart';
import '../review_prompt.dart';

/// Root application state: everything the app stores, in one JSON document.
class AppState {
  const AppState({
    this.circles = const [],
    this.localeCode = 'system',
    this.themeCode = 'system',
    this.accentColor = 0xFFD9593D,
    this.defaultCurrency = 'USD',
    this.remindersOn = false,
  });

  final List<Circle> circles;
  final String localeCode;
  final String themeCode;
  final int accentColor;
  final String defaultCurrency;
  final bool remindersOn;

  AppState copyWith({
    List<Circle>? circles,
    String? localeCode,
    String? themeCode,
    int? accentColor,
    String? defaultCurrency,
    bool? remindersOn,
  }) =>
      AppState(
        circles: circles ?? this.circles,
        localeCode: localeCode ?? this.localeCode,
        themeCode: themeCode ?? this.themeCode,
        accentColor: accentColor ?? this.accentColor,
        defaultCurrency: defaultCurrency ?? this.defaultCurrency,
        remindersOn: remindersOn ?? this.remindersOn,
      );

  Circle? circleById(String id) {
    for (final c in circles) {
      if (c.id == id) return c;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'schema': 1,
        'circles': circles.map((c) => c.toJson()).toList(),
        'locale': localeCode,
        'theme': themeCode,
        'accent': accentColor,
        'currency': defaultCurrency,
        'reminders': remindersOn,
      };

  factory AppState.fromJson(Map<String, dynamic> j) => AppState(
        circles: ((j['circles'] as List?) ?? const [])
            .map((e) => Circle.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        localeCode: (j['locale'] as String?) ?? 'system',
        themeCode: (j['theme'] as String?) ?? 'system',
        // A stored state written before the accent existed has no key. It must
        // land on the current accent, not the teal the app used to ship: a
        // migrated user would otherwise get teal on a sand and terracotta
        // design, which reads as a bug rather than a preference.
        accentColor: (j['accent'] as int?) ?? AppColors.terracotta.toARGB32(),
        defaultCurrency: (j['currency'] as String?) ?? 'USD',
        remindersOn: (j['reminders'] as bool?) ?? false,
      );
}

const _fileName = 'savings_circle_data.json';

/// Loads the persisted state from disk before runApp.
Future<AppState> loadInitialState() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$_fileName');
    if (!file.existsSync()) return const AppState();
    final raw = await file.readAsString();
    return AppState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (e) {
    debugPrint('State load failed, starting empty: $e');
    return const AppState();
  }
}

final initialStateProvider = Provider<AppState>(
  (ref) => throw UnimplementedError('initialStateProvider must be overridden'),
);

final appProvider =
    NotifierProvider<AppController, AppState>(AppController.new);

class AppController extends Notifier<AppState> {
  @override
  AppState build() => ref.read(initialStateProvider);

  int _counter = 0;

  Future<void> _persist(AppState s) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_fileName');
      await file.writeAsString(jsonEncode(s.toJson()));
    } catch (e) {
      debugPrint('State save failed: $e');
    }
  }

  void _set(AppState s) {
    final previous = state;
    state = s;
    _persist(s);
    final relevant = s.circles != previous.circles ||
        s.remindersOn != previous.remindersOn ||
        s.localeCode != previous.localeCode;
    // Only touch the notification plugin when reminders are (or just were) on.
    if (relevant && (s.remindersOn || previous.remindersOn)) {
      Reminders.sync(s);
    }
  }

  String newId() =>
      DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
      (_counter++).toRadixString(36);

  // ── Preferences ──
  void setLocale(String code) => _set(state.copyWith(localeCode: code));
  void setTheme(String code) => _set(state.copyWith(themeCode: code));
  void setAccent(int value) => _set(state.copyWith(accentColor: value));
  void setCurrency(String code) => _set(state.copyWith(defaultCurrency: code));
  void setReminders(bool on) => _set(state.copyWith(remindersOn: on));

  // ── Circles ──
  /// Saves a circle; assigns ids to the circle and to any new member.
  Circle saveCircle(Circle circle) {
    final members = [
      for (final m in circle.members)
        m.id.isEmpty
            ? Member(
                id: newId(),
                name: m.name,
                phone: m.phone,
                payoutNote: m.payoutNote)
            : m,
    ];
    final saved =
        circle.copyWith(id: circle.id.isEmpty ? newId() : circle.id, members: members);
    final exists = state.circles.any((c) => c.id == saved.id);
    _set(state.copyWith(
      circles: exists
          ? [for (final c in state.circles) c.id == saved.id ? saved : c]
          : [saved, ...state.circles],
    ));
    return saved;
  }

  void deleteCircle(String id) => _set(
      state.copyWith(circles: state.circles.where((c) => c.id != id).toList()));

  void _update(String id, Circle Function(Circle) f) => _set(state.copyWith(
      circles: [for (final c in state.circles) c.id == id ? f(c) : c]));

  void togglePaid(String circleId, int round, String memberId) =>
      _update(circleId, (c) {
        final key = '$round|$memberId';
        final next = {...c.paid};
        if (!next.remove(key)) {
          next.add(key);
          ReviewPrompt.afterSuccess();
        }
        return c.copyWith(paid: next);
      });

  /// Marks every member as paid for [round] (or clears them all).
  void setAllPaid(String circleId, int round, bool value) =>
      _update(circleId, (c) {
        final next = {...c.paid}..removeWhere((k) => k.startsWith('$round|'));
        if (value) {
          for (final m in c.members) {
            next.add('$round|${m.id}');
          }
        }
        return c.copyWith(paid: next);
      });

  void togglePayout(String circleId, int round) => _update(circleId, (c) {
        final next = {...c.payouts};
        if (!next.remove(round)) next.add(round);
        return c.copyWith(payouts: next);
      });

  /// Random draw of the payout order (only before any activity).
  void shuffleOrder(String circleId, {int? seed}) => _update(circleId, (c) {
        if (c.hasActivity) return c;
        final used = seed ?? (Random().nextInt(2147483646) + 1);
        final list = [...c.members]..shuffle(Random(used));
        return c.copyWith(
          members: list,
          drawSeed: used,
          drawnAt: DateTime.now().toIso8601String(),
        );
      });

  /// [newIndex] is the position after the item was removed (onReorderItem).
  void reorder(String circleId, int oldIndex, int newIndex) =>
      _update(circleId, (c) {
        if (c.hasActivity) return c;
        final list = [...c.members];
        list.insert(newIndex, list.removeAt(oldIndex));
        return c.copyWith(members: list);
      });

  void renameMember(
    String circleId,
    String memberId,
    String name,
    String phone, {
    String? payoutNote,
  }) =>
      _update(circleId, (c) => c.copyWith(members: [
            for (final m in c.members)
              m.id == memberId
                  ? m.copyWith(name: name, phone: phone, payoutNote: payoutNote)
                  : m,
          ]));

  /// Replaces all data from a backup JSON string. Returns false if invalid.
  bool restore(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map<String, dynamic> || decoded['circles'] is! List) {
        return false;
      }
      final restored = AppState.fromJson(decoded);
      _set(restored.copyWith(
        localeCode: state.localeCode,
        themeCode: state.themeCode,
      ));
      return true;
    } catch (_) {
      return false;
    }
  }

  String backupJson() => jsonEncode(state.toJson());
}

/// One upcoming obligation across all circles, for the schedule tab.
class UpcomingRound {
  const UpcomingRound(this.circle, this.round, this.due);
  final Circle circle;
  final int round;
  final DateTime due;
}

/// The current round of every unfinished circle, soonest first.
List<UpcomingRound> upcomingRounds(AppState s) {
  final list = <UpcomingRound>[
    for (final c in s.circles)
      if (c.rounds > 0 && !c.finished)
        UpcomingRound(c, c.currentRound, c.dueDate(c.currentRound)),
  ];
  list.sort((a, b) => a.due.compareTo(b.due));
  return list;
}

/// Money still to collect in current rounds across all circles, grouped by
/// currency code.
Map<String, double> outstandingByCurrency(AppState s) {
  final out = <String, double>{};
  for (final c in s.circles) {
    if (c.rounds == 0 || c.finished) continue;
    final r = c.currentRound;
    final missing = (c.members.length - c.paidCount(r)) * c.amount;
    if (missing > 0) out[c.currency] = (out[c.currency] ?? 0) + missing;
  }
  return out;
}
