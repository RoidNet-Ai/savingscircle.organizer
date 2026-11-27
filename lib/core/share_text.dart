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
