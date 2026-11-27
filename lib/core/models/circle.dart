/// How often the circle collects contributions and pays one member.
enum Frequency { weekly, biweekly, monthly }

Frequency frequencyFrom(String? code) => Frequency.values.firstWhere(
      (f) => f.name == code,
      orElse: () => Frequency.monthly,
    );

/// Formats a date as an ISO key (yyyy-MM-dd) used for storage.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

class Member {
  const Member({
    required this.id,
    required this.name,
    this.phone = '',
    this.payoutNote = '',
  });

  final String id;
  final String name;
  final String phone;

  /// Private note, e.g. how this member wants to receive the pot.
  final String payoutNote;

  Member copyWith({String? name, String? phone, String? payoutNote}) => Member(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        payoutNote: payoutNote ?? this.payoutNote,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'phone': phone, 'payoutNote': payoutNote};

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        id: (j['id'] as String?) ?? '',
        name: (j['name'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        payoutNote: (j['payoutNote'] as String?) ?? '',
      );
}

/// A contribution that is overdue: [member] has not paid [round].
class LateEntry {
  const LateEntry(this.round, this.member);
  final int round;
  final Member member;
}

/// One savings circle (jamiya / ROSCA): every member pays [amount] each
/// round and one member, in [members] order, receives the whole pot.
class Circle {
  const Circle({
    required this.id,
    required this.name,
    this.amount = 0,
    this.currency = 'USD',
    this.frequency = Frequency.monthly,
    required this.startDate,
    this.members = const [],
    this.paid = const {},
    this.payouts = const {},
    this.note = '',
    this.colorValue = 0xFF00796B,
    this.drawSeed = 0,
    this.drawnAt = '',
  });

  final String id;
  final String name;
  final double amount;
  final String currency;
  final Frequency frequency;

  /// ISO date (yyyy-MM-dd) of the first round.
  final String startDate;

  /// Members in payout order: index = round they receive the pot.
  final List<Member> members;

  /// Paid contributions, stored as `round|memberId`.
  final Set<String> paid;

  /// Rounds whose pot has been handed to the recipient.
  final Set<int> payouts;
  final String note;
  final int colorValue;

  /// Seed of the last random draw (0 = order was never drawn). Anyone can
  /// replay the draw from the seed, so it works as a fairness record.
  final int drawSeed;

  /// ISO date-time of the last random draw, empty when never drawn.
  final String drawnAt;

  int get rounds => members.length;
  double get pot => amount * members.length;
  bool get hasActivity => paid.isNotEmpty || payouts.isNotEmpty;

  Circle copyWith({
    String? name,
    double? amount,
    String? currency,
    Frequency? frequency,
    String? startDate,
    List<Member>? members,
    Set<String>? paid,
    Set<int>? payouts,
    String? note,
    int? colorValue,
    String? id,
    int? drawSeed,
    String? drawnAt,
  }) =>
      Circle(
        id: id ?? this.id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        currency: currency ?? this.currency,
        frequency: frequency ?? this.frequency,
        startDate: startDate ?? this.startDate,
        members: members ?? this.members,
        paid: paid ?? this.paid,
        payouts: payouts ?? this.payouts,
        note: note ?? this.note,
        colorValue: colorValue ?? this.colorValue,
        drawSeed: drawSeed ?? this.drawSeed,
        drawnAt: drawnAt ?? this.drawnAt,
      );

  /// Due date of [round] (0-based). Monthly rounds clamp to month length.
  DateTime dueDate(int round) {
    final s = parseDateKey(startDate);
    switch (frequency) {
      case Frequency.weekly:
        return DateTime(s.year, s.month, s.day + 7 * round);
      case Frequency.biweekly:
        return DateTime(s.year, s.month, s.day + 14 * round);
      case Frequency.monthly:
        final total = s.month - 1 + round;
        final year = s.year + total ~/ 12;
        final month = total % 12 + 1;
        final last = DateTime(year, month + 1, 0).day;
        return DateTime(year, month, s.day > last ? last : s.day);
    }
  }

  Member recipient(int round) => members[round];

  bool isPaid(int round, String memberId) => paid.contains('$round|$memberId');

  int paidCount(int round) =>
      members.where((m) => isPaid(round, m.id)).length;

  double collected(int round) => paidCount(round) * amount;

  bool roundComplete(int round) =>
      members.isNotEmpty && paidCount(round) == members.length;

  bool isPaidOut(int round) => payouts.contains(round);

  /// First round whose pot has not been handed over yet; [rounds] when the
  /// whole circle is finished.
  int get currentRound {
    for (var r = 0; r < rounds; r++) {
      if (!payouts.contains(r)) return r;
    }
    return rounds;
  }

  bool get finished => rounds > 0 && currentRound >= rounds;

  /// Fraction of all contributions collected, 0..1.
  double get progress {
    final total = rounds * members.length;
    if (total == 0) return 0;
    return paid.length / total;
  }

  /// Members who have not paid [round] yet.
  List<Member> unpaid(int round) =>
      members.where((m) => !isPaid(round, m.id)).toList();

  double totalPaidBy(String memberId) =>
      paid.where((k) => k.endsWith('|$memberId')).length * amount;

  /// Contributions that are past their due date and still unpaid, oldest
  /// round first. Rounds already handed over count too.
  List<LateEntry> lateEntries(DateTime today) {
    final out = <LateEntry>[];
    for (var r = 0; r < rounds; r++) {
      if (daysUntil(r, today) >= 0) break;
      for (final m in unpaid(r)) {
        out.add(LateEntry(r, m));
      }
    }
    return out;
  }

  /// Days from [today] until [round] is due (negative when late).
  int daysUntil(int round, DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    return dueDate(round).difference(t).inDays;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'amount': amount,
        'currency': currency,
        'frequency': frequency.name,
        'startDate': startDate,
        'members': members.map((m) => m.toJson()).toList(),
        'paid': paid.toList()..sort(),
        'payouts': payouts.toList()..sort(),
        'note': note,
        'color': colorValue,
        'drawSeed': drawSeed,
        'drawnAt': drawnAt,
      };

  factory Circle.fromJson(Map<String, dynamic> j) => Circle(
        id: (j['id'] as String?) ?? '',
        name: (j['name'] as String?) ?? '',
        amount: ((j['amount'] as num?) ?? 0).toDouble(),
        currency: (j['currency'] as String?) ?? 'USD',
        frequency: frequencyFrom(j['frequency'] as String?),
        startDate: (j['startDate'] as String?) ?? dateKey(DateTime.now()),
        members: ((j['members'] as List?) ?? const [])
            .map((e) => Member.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        paid: ((j['paid'] as List?) ?? const []).cast<String>().toSet(),
        payouts: ((j['payouts'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toSet(),
        note: (j['note'] as String?) ?? '',
        colorValue: (j['color'] as int?) ?? 0xFF00796B,
        drawSeed: (j['drawSeed'] as num?)?.toInt() ?? 0,
        drawnAt: (j['drawnAt'] as String?) ?? '',
      );
}
