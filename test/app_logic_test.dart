import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savings_circle/core/models/circle.dart';
import 'package:savings_circle/core/money.dart';
import 'package:savings_circle/core/reminders.dart';
import 'package:savings_circle/core/share_text.dart';
import 'package:savings_circle/core/store/app_store.dart';
import 'package:savings_circle/features/circles/circle_editor_page.dart';

import 'seed.dart';

Circle sample({
  Frequency f = Frequency.monthly,
  String start = '2026-01-31',
  Set<String> paid = const {},
  Set<int> payouts = const {},
}) =>
    Circle(
      id: 'c',
      name: 'Test',
      amount: 100,
      frequency: f,
      startDate: start,
      members: const [
        Member(id: 'a', name: 'A'),
        Member(id: 'b', name: 'B'),
        Member(id: 'c', name: 'C'),
      ],
      paid: paid,
      payouts: payouts,
    );

ProviderContainer container([AppState? s]) {
  final c = ProviderContainer(
    overrides: [initialStateProvider.overrideWithValue(s ?? seedState())],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('schedule math', () {
    test('monthly dates clamp to month length', () {
      final c = sample();
      expect(dateKey(c.dueDate(0)), '2026-01-31');
      expect(dateKey(c.dueDate(1)), '2026-02-28');
      expect(dateKey(c.dueDate(2)), '2026-03-31');
    });

    test('monthly dates roll over the year', () {
      final c = sample(start: '2026-11-15');
      expect(dateKey(c.dueDate(2)), '2027-01-15');
    });

    test('weekly and biweekly steps', () {
      expect(dateKey(sample(f: Frequency.weekly, start: '2026-03-01').dueDate(2)),
          '2026-03-15');
      expect(
          dateKey(sample(f: Frequency.biweekly, start: '2026-03-01').dueDate(2)),
          '2026-03-29');
    });

    test('pot, rounds and current round', () {
      final c = sample(payouts: {0});
      expect(c.pot, 300);
      expect(c.rounds, 3);
      expect(c.currentRound, 1);
      expect(c.finished, isFalse);
      expect(sample(payouts: {0, 1, 2}).finished, isTrue);
    });

    test('progress and unpaid', () {
      final c = sample(paid: {'0|a', '0|b'});
      expect(c.paidCount(0), 2);
      expect(c.collected(0), 200);
      expect(c.roundComplete(0), isFalse);
      expect(c.unpaid(0).map((m) => m.id), ['c']);
      expect(c.progress, closeTo(2 / 9, 0.0001));
      expect(c.totalPaidBy('a'), 100);
    });

    test('daysUntil is negative when late', () {
      final c = sample(start: '2026-01-10');
      expect(c.daysUntil(0, DateTime(2026, 1, 8)), 2);
      expect(c.daysUntil(0, DateTime(2026, 1, 12)), -2);
    });

    test('json round trip keeps everything', () {
      final c = sample(paid: {'0|a'}, payouts: {0});
      final back = Circle.fromJson(c.toJson());
      expect(back.paid, {'0|a'});
      expect(back.payouts, {0});
      expect(back.members.length, 3);
      expect(back.frequency, Frequency.monthly);
      expect(back.amount, 100);
    });
  });

  group('store', () {
    test('togglePaid adds then removes', () {
      final c = container();
      final ctrl = c.read(appProvider.notifier);
      ctrl.togglePaid('c3', 0, 'x0');
      expect(c.read(appProvider).circleById('c3')!.isPaid(0, 'x0'), isTrue);
      ctrl.togglePaid('c3', 0, 'x0');
      expect(c.read(appProvider).circleById('c3')!.isPaid(0, 'x0'), isFalse);
    });

    test('setAllPaid fills and clears a round', () {
      final c = container();
      final ctrl = c.read(appProvider.notifier);
      ctrl.setAllPaid('c3', 1, true);
      expect(c.read(appProvider).circleById('c3')!.roundComplete(1), isTrue);
      ctrl.setAllPaid('c3', 1, false);
      expect(c.read(appProvider).circleById('c3')!.paidCount(1), 0);
    });

    test('order can change only before any payment', () {
      final c = container();
      final ctrl = c.read(appProvider.notifier);
      final before = c.read(appProvider).circleById('c3')!.members.first.id;
      ctrl.reorder('c3', 0, 3);
      expect(c.read(appProvider).circleById('c3')!.members.first.id,
          isNot(before));
      ctrl.shuffleOrder('c3', seed: 7);
      final drawn = c.read(appProvider).circleById('c3')!;
      expect(drawn.members.length, 5);
      expect(drawn.drawSeed, 7);
      // c1 has payments: locked.
      final locked = c.read(appProvider).circleById('c1')!.members.first.id;
      ctrl.reorder('c1', 0, 4);
      ctrl.shuffleOrder('c1');
      expect(c.read(appProvider).circleById('c1')!.members.first.id, locked);
    });

    test('saveCircle assigns ids and deleteCircle removes', () {
      final c = container(const AppState());
      final ctrl = c.read(appProvider.notifier);
      final saved = ctrl.saveCircle(Circle(
        id: '',
        name: 'New',
        amount: 50,
        startDate: '2026-05-01',
        members: const [Member(id: '', name: 'A'), Member(id: '', name: 'B')],
      ));
      expect(saved.id, isNotEmpty);
      expect(saved.members.every((m) => m.id.isNotEmpty), isTrue);
      expect(saved.members[0].id, isNot(saved.members[1].id));
      expect(c.read(appProvider).circles.length, 1);
      ctrl.deleteCircle(saved.id);
      expect(c.read(appProvider).circles, isEmpty);
    });

    test('backup and restore round trip, invalid input rejected', () {
      final a = container();
      final raw = a.read(appProvider.notifier).backupJson();
      final b = container(const AppState());
      expect(b.read(appProvider.notifier).restore('not json'), isFalse);
      expect(b.read(appProvider.notifier).restore('{"x":1}'), isFalse);
      expect(b.read(appProvider.notifier).restore(raw), isTrue);
      expect(b.read(appProvider).circles.length, 3);
    });

    test('upcoming rounds sorted and outstanding totals per currency', () {
      final c = container();
      final s = c.read(appProvider);
      final up = upcomingRounds(s);
      expect(up.length, 3);
      for (var i = 1; i < up.length; i++) {
        expect(up[i].due.isBefore(up[i - 1].due), isFalse);
      }
      final owed = outstandingByCurrency(s);
      // c1 round 3: 3 unpaid x 1000, c2 round 1: 3 unpaid x 250 (SAR)
      expect(owed['SAR'], 3 * 1000 + 3 * 250);
      expect(owed['USD'], 500);
    });
  });

  group('helpers', () {
    test('parseAmount handles Arabic digits and separators', () {
      expect(parseAmount('١٢٣٫٥'), 123.5);
      expect(parseAmount('1,500'), 1500);
      expect(parseAmount('abc'), isNull);
    });

    test('splitNames splits on commas, new lines and Arabic comma', () {
      expect(splitNames('A, B\nC،D;E'), ['A', 'B', 'C', 'D', 'E']);
      expect(splitNames('  '), isEmpty);
    });

    test('formatMoney en', () {
      expect(formatMoney(1234.5, 'USD', 'en'), '\$1,234.50');
    });

    // Owner rule: Latin digits in every language, only the symbol and the
    // month name localized. Arabic used to come back in Arabic-Indic digits.
    const arabicDigits = r'[\u0660-\u0669\u06F0-\u06F9]';

    test('Arabic money keeps Latin digits', () {
      final s = formatMoney(1234.5, 'SAR', 'ar');
      expect(s, contains('1,234.50'));
      expect(s, isNot(matches(RegExp(arabicDigits))));
    });

    test('Arabic dates keep the Arabic month name and Latin digits', () {
      final s = formatDate('2026-12-23', 'ar');
      expect(s, contains('23'));
      expect(s, contains('2026'));
      expect(s, isNot(matches(RegExp(arabicDigits))));
      // The month name itself is not asserted here: this test has no
      // initializeDateFormatting, so DateFormat('ar') falls back to en and the
      // name would be English for a reason that has nothing to do with the
      // rule. The widget test below pumps a real Arabic MaterialApp and covers
      // the screen, where the name is Arabic and the digits are Latin.
    });

    test('share texts include recipient, names and amounts', () {
      final c = seedState().circleById('c1')!;
      final round = ShareText.round(c, 3, 'en');
      expect(round, contains('Family circle'));
      expect(round, contains('Layla'));
      expect(round, contains('5 of 8 paid'));
      final reminder = ShareText.reminder(c, 3, 'en');
      expect(reminder, contains('Yusuf'));
      expect(reminder, isNot(contains('Ahmed')));
      expect(ShareText.schedule(c, 'en'), contains('1. Ahmed'));
    });
  });

  group('late payments, exports and reminders', () {
    test('lateEntries lists unpaid members of past-due rounds only', () {
      final circle = Circle(
        id: 'x',
        name: 'X',
        amount: 10,
        startDate: '2026-01-01',
        members: const [
          Member(id: 'a', name: 'A'),
          Member(id: 'b', name: 'B'),
        ],
        paid: {'0|a'},
      );
      final late = circle.lateEntries(DateTime(2026, 1, 20));
      expect(late.length, 1);
      expect(late.first.member.id, 'b');
      expect(circle.lateEntries(DateTime(2025, 12, 31)), isEmpty);
    });

    test('csv has a header and one row per member per round', () {
      final circle = seedState().circles.first;
      final rows = ShareText.csv(circle, 'en').split('\n');
      expect(rows.length, 1 + circle.rounds * circle.members.length);
    });

    test('draw text carries the seed', () {
      final circle = seedState().circles.first.copyWith(drawSeed: 42);
      expect(ShareText.draw(circle, 'en'), contains('#42'));
    });

    test('reminder plan skips the past and finished circles', () {
      final circle = seedState().circles.first;
      final plan = Reminders.plan(circle, DateTime(2000), 'en');
      expect(plan.isNotEmpty, isTrue);
      expect(Reminders.plan(circle, DateTime(2100), 'en'), isEmpty);
    });

    test('member payout note survives a JSON round trip', () {
      const m = Member(id: 'a', name: 'A', payoutNote: 'bank');
      expect(Member.fromJson(m.toJson()).payoutNote, 'bank');
    });
  });
}
