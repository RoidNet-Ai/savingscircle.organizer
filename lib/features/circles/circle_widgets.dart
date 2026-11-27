import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/models/circle.dart';

/// Small colored pill used for round and due-date status.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 10, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Due-date pill for [round] of [circle], relative to [today].
Widget duePill(BuildContext context, Circle circle, int round, DateTime today) {
  final scheme = Theme.of(context).colorScheme;
  final days = circle.daysUntil(round, today);
  if (days < 0) {
    return StatusPill(
        text: context.tr('overdueDays', {'n': '${-days}'}),
        color: scheme.error);
  }
  if (days == 0) {
    return StatusPill(text: context.tr('dueToday'), color: scheme.error);
  }
  return StatusPill(
    text: context.tr('dueInDays', {'n': '$days'}),
    color: days <= 3 ? const Color(0xFFEF6C00) : scheme.primary,
  );
}

/// Round avatar: a colored circle with the circle's initial.
class CircleAvatarMark extends StatelessWidget {
  const CircleAvatarMark({super.key, required this.circle, this.size = 44});

  final Circle circle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(circle.colorValue);
    final name = circle.name.trim();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(Icons.groups_rounded,
          color: Colors.white, size: size * 0.55, semanticLabel: name),
    );
  }
}
