import 'package:savings_circle/core/models/circle.dart';
import 'package:savings_circle/core/store/app_store.dart';

/// Realistic demo data used by widget tests and the screenshot generator.
/// Dates are relative to today so statuses (due soon, paid out) look right.
AppState seedState({bool arabic = false, bool extra = false, String lang = ''}) {
  final code = lang.isNotEmpty ? lang : (arabic ? 'ar' : 'en');
  String pick(String en, String ar, String fr, String es) =>
      switch (code) { 'ar' => ar, 'fr' => fr, 'es' => es, _ => en };
  final names = switch (code) {
    'ar' => ['أحمد', 'سارة', 'عمر', 'ليلى', 'خالد', 'نور', 'يوسف', 'هدى'],
    'fr' => ['Karim', 'Awa', 'Sophie', 'Moussa', 'Fatou', 'Julien', 'Nadia', 'Ibrahim'],
    'es' => ['Carlos', 'Lupita', 'Diego', 'Marisol', 'Javier', 'Ximena', 'Andrés', 'Rosa'],
    _ => ['Ahmed', 'Sara', 'Omar', 'Layla', 'Khaled', 'Noor', 'Yusuf', 'Huda'],
  };
  List<Member> members(String prefix, int n) => [
        for (var i = 0; i < n; i++) Member(id: '$prefix$i', name: names[i]),
      ];

  final now = DateTime.now();

  // Family circle: monthly, 8 members, 3 payouts done, round 4 collecting.
  final family = members('f', 8);
  final familyPaid = <String>{
    for (var r = 0; r < 3; r++)
      for (final m in family) '$r|${m.id}',
    for (var i = 0; i < 5; i++) '3|${family[i].id}',
  };
  final c1 = Circle(
    id: 'c1',
    name: pick('Family circle', 'جمعية العائلة', 'Tontine famille', 'Tanda familiar'),
    amount: 1000,
    currency: 'SAR',
    frequency: Frequency.monthly,
    startDate: dateKey(DateTime(now.year, now.month - 3, now.day + 4)),
    members: family,
    paid: familyPaid,
    payouts: {0, 1, 2},
    note: pick('Pay by the 5th of each month. Late payments wait for the next round.', 'الدفع قبل يوم 5 من كل شهر. المتأخر يؤجَّل للدور القادم.', 'Payer avant le 5 de chaque mois. Un retard attend le tour suivant.', 'Pagar antes del día 5 de cada mes. Los pagos tardíos esperan a la siguiente ronda.'),
    colorValue: 0xFF00796B,
  );

  // Coworkers circle: weekly, 6 members, first payout done.
  final work = members('w', 6);
  final c2 = Circle(
    id: 'c2',
    name: pick('Coworkers circle', 'جمعية الموظفين', 'Tontine collègues', 'Tanda del trabajo'),
    amount: 250,
    currency: 'SAR',
    frequency: Frequency.weekly,
    startDate: dateKey(now.subtract(const Duration(days: 4))),
    members: work,
    paid: {
      for (final m in work) '0|${m.id}',
      for (var i = 0; i < 3; i++) '1|${work[i].id}',
    },
    payouts: {0},
    colorValue: 0xFF1565C0,
  );

  // Friends circle: starts soon, nothing recorded yet.
  final c3 = Circle(
    id: 'c3',
    name: pick('Friends circle', 'جمعية الأصدقاء', 'Tontine entre amis', 'Cundina de amigos'),
    amount: 100,
    currency: 'USD',
    frequency: Frequency.monthly,
    startDate: dateKey(now.add(const Duration(days: 12))),
    members: members('x', 5),
    colorValue: 0xFF6A1B9A,
  );

  final more = <Circle>[];
  if (extra) {
    // Two more circles so list and schedule screens look full in store
    // screenshots. Kept out of the default seed so test totals stay simple.
    more.addAll([
      Circle(
        id: 'c4',
        name: pick('Neighbors circle', 'جمعية الجيران', 'Tontine du quartier', 'Tanda de vecinos'),
        amount: 500,
        currency: 'SAR',
        frequency: Frequency.monthly,
        startDate: dateKey(DateTime(now.year, now.month - 1, now.day + 9)),
        members: members('n', 7),
        paid: {
          // Two members are late on round 1 (shown on the home screen).
          for (var i = 0; i < 5; i++) '0|n$i',
          for (var i = 0; i < 2; i++) '1|n$i',
        },
        payouts: {0},
        colorValue: 0xFFAD1457,
      ),
      Circle(
        id: 'c5',
        name: pick('Eid savings', 'جمعية العيد', 'Épargne de fin d\'année', 'Ahorro de fin de año'),
        amount: 300,
        currency: 'AED',
        frequency: Frequency.biweekly,
        startDate: dateKey(now.add(const Duration(days: 3))),
        members: members('e', 6),
        colorValue: 0xFFE65100,
      ),
    ]);
  }

  return AppState(
    circles: [c1, c2, c3, ...more],
    remindersOn: extra,
    localeCode: code,
    defaultCurrency: 'SAR',
  );
}
