import 'models/circle.dart';
import 'money.dart';
import 'l10n/strings.dart';

/// Plain-text messages meant to be pasted into WhatsApp or any chat app.
class ShareText {
  /// Status of one round: recipient, date, who paid and who still owes.
  static String round(Circle c, int round, String lang) {
    final s = Strings(lang);
    final b = StringBuffer()
      ..writeln('${c.name} — ${s.t('roundN', {'n': '${round + 1}'})}')
      ..writeln(
          '${s.t('recipient')}: ${c.recipient(round).name}')
      ..writeln('${s.t('dueDate')}: ${formatDate(dateKey(c.dueDate(round)), lang)}')
      ..writeln(
          '${s.t('contributionLabel')}: ${formatMoneyCompact(c.amount, c.currency, lang)}')
      ..writeln(
          '${s.t('potLabel')}: ${formatMoneyCompact(c.pot, c.currency, lang)}')
      ..writeln();
    for (final m in c.members) {
      b.writeln('${c.isPaid(round, m.id) ? '✅' : '⬜'} ${m.name}');
    }
    b
      ..writeln()
      ..write(s.t('collectedOf', {
        'paid': '${c.paidCount(round)}',
        'total': '${c.members.length}',
      }));
    return b.toString();
  }

  /// Friendly reminder listing everyone who has not paid [round].
  static String reminder(Circle c, int round, String lang) {
    final s = Strings(lang);
    final names = c.unpaid(round).map((m) => '• ${m.name}').join('\n');
    return s.t('reminderBody', {
      'circle': c.name,
      'round': '${round + 1}',
      'amount': formatMoneyCompact(c.amount, c.currency, lang),
      'date': formatDate(dateKey(c.dueDate(round)), lang),
      'names': names,
    });
  }

  /// Ledger of every contribution as CSV (opens in Excel / Sheets).
  static String csv(Circle c, String lang) {
    final s = Strings(lang);
    String q(String v) => '"${v.replaceAll('"', '""')}"';
    final b = StringBuffer()
      ..writeln([
        s.t('csvRound'),
        s.t('dueDate'),
        s.t('recipient'),
        s.t('csvMember'),
        s.t('csvPaid'),
        s.t('contributionLabel'),
      ].map(q).join(','));
    for (var r = 0; r < c.rounds; r++) {
      for (final m in c.members) {
        b.writeln([
          '${r + 1}',
          dateKey(c.dueDate(r)),
          c.recipient(r).name,
          m.name,
          c.isPaid(r, m.id) ? s.t('yes') : s.t('no'),
          c.amount.toStringAsFixed(2),
        ].map(q).join(','));
      }
    }
    return b.toString().trimRight();
  }

  /// What one member has paid and when they receive the pot.
  static String statement(Circle c, Member m, String lang) {
    final s = Strings(lang);
    final turn = c.members.indexWhere((x) => x.id == m.id);
    final b = StringBuffer()
      ..writeln('${c.name} — ${m.name}')
      ..writeln(
          '${s.t('contributionLabel')}: ${formatMoneyCompact(c.amount, c.currency, lang)}')
      ..writeln(s.t('receivesOn',
          {'date': formatDate(dateKey(c.dueDate(turn)), lang)}))
      ..writeln();
    for (var r = 0; r < c.rounds; r++) {
      b.writeln(
          '${c.isPaid(r, m.id) ? '✅' : '⬜'} ${s.t('roundN', {'n': '${r + 1}'})} · ${formatDate(dateKey(c.dueDate(r)), lang)}');
    }
    b
      ..writeln()
      ..write(s.t('paidSoFar', {
        'amount': formatMoneyCompact(c.totalPaidBy(m.id), c.currency, lang),
      }));
    return b.toString();
  }

  /// Draw result with its fairness record (seed and time).
  static String draw(Circle c, String lang) {
    final s = Strings(lang);
    final when = c.drawnAt.isEmpty ? '' : c.drawnAt.substring(0, 16).replaceFirst('T', ' ');
    final b = StringBuffer()
      ..writeln('${c.name} — ${s.t('drawResult')}')
      ..writeln();
    for (var i = 0; i < c.members.length; i++) {
      b.writeln('${i + 1}. ${c.members[i].name}');
    }
    b
      ..writeln()
      ..write(s.t('drawRecord', {'seed': '${c.drawSeed}', 'when': when}));
    return b.toString();
  }

  /// Full payout schedule of the circle.
  static String schedule(Circle c, String lang) {
    final s = Strings(lang);
    final b = StringBuffer()
      ..writeln(c.name)
      ..writeln(
          '${formatMoneyCompact(c.amount, c.currency, lang)} · ${s.t('freq_${c.frequency.name}')} · ${s.t('potLabel')} ${formatMoneyCompact(c.pot, c.currency, lang)}')
      ..writeln();
    for (var r = 0; r < c.rounds; r++) {
      b.writeln(
          '${r + 1}. ${c.recipient(r).name} — ${formatDate(dateKey(c.dueDate(r)), lang)}${c.isPaidOut(r) ? ' ✅' : ''}');
    }
    return b.toString().trimRight();
  }
}
