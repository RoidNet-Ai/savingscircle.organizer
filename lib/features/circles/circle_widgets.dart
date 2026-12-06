import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/models/circle.dart';

/// WCAG contrast ratio between two opaque colors (1 to 21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Returns [fg] shifted in lightness until it reaches [minRatio] against
/// [bg]. Darkens on light backgrounds and lightens on dark ones.
Color readableOn(Color fg, Color bg, {double minRatio = 4.8}) {
  if (contrastRatio(fg, bg) >= minRatio) return fg;
  final hsl = HSLColor.fromColor(fg);
  final darken = bg.computeLuminance() > 0.4;
  var l = hsl.lightness;
  for (var i = 0; i < 40; i++) {
    l = darken ? l - 0.025 : l + 0.025;
    final c = hsl.withLightness(l.clamp(0.0, 1.0)).toColor();
    if (contrastRatio(c, bg) >= minRatio || l <= 0 || l >= 1) return c;
  }
  return darken ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
}

/// Small colored pill used for round and due-date status. The text color is
/// adjusted so it always meets WCAG AA against its own tinted fill.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = Color.alphaBlend(
        color.withValues(alpha: 0.16), scheme.surfaceContainerLow);
    final textColor = readableOn(color, fill, minRatio: 5);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 10, 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: textColor, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Due-date pill for [round] of [circle], relative to [today].
/// Natural due wording with proper plurals per language.
String _dueText(BuildContext context, int days) {
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  if (days == 1) return context.tr('dueTomorrow');
  if (days == 2) return context.tr('dueInTwo');
  if (ar && days > 10) return context.tr('dueInDaysMany', {'n': '$days'});
  return context.tr('dueInDays', {'n': '$days'});
}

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
    text: _dueText(context, days),
    color: days <= 3 ? const Color(0xFFE65100) : scheme.primary,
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
