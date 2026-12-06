import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/models/circle.dart';
import '../../core/theme/app_theme.dart';

/// The circle drawn as a wheel: one segment per member in payout order,
/// the current receiver highlighted in saffron, paid members filled in
/// terracotta. Tapping a member's segment marks their current-round
/// contribution paid (or undoes it).
class CircleWheel extends StatelessWidget {
  const CircleWheel({
    super.key,
    required this.circle,
    required this.round,
    required this.size,
    this.onMarkPaid,
    this.rotation = 0,
  });

  final Circle circle;
  final int round;
  final double size;

  /// Called with the member id of the tapped segment.
  final ValueChanged<String>? onMarkPaid;

  /// Wheel rotation in radians (used by the spin-and-reveal draw).
  final double rotation;

  int _segmentAt(Offset pos) {
    final c = Offset(size / 2, size / 2);
    final v = pos - c;
    final r = v.distance;
    if (r < size * 0.17 || r > size / 2) return -1;
    var a = atan2(v.dy, v.dx) + pi / 2 - rotation;
    while (a < 0) {
      a += 2 * pi;
    }
    final n = circle.members.length;
    final i = (a / (2 * pi) * n).floor() % n;
    return i;
  }

  @override
  Widget build(BuildContext context) {
    final n = circle.members.length;
    return SizedBox(
      width: size,
      height: size,
      child: GestureDetector(
        onTapDown: onMarkPaid == null || n == 0
            ? null
            : (d) {
                final i = _segmentAt(d.localPosition);
                if (i >= 0) onMarkPaid!(circle.members[i].id);
              },
        child: CustomPaint(
          painter: _WheelPainter(
            circle: circle,
            round: round,
            rotation: rotation,
            initialStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.plum,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({
    required this.circle,
    required this.round,
    required this.rotation,
    required this.initialStyle,
  });

  final Circle circle;
  final int round;
  final double rotation;
  final TextStyle? initialStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final n = circle.members.length;
    if (n == 0) return;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    const gap = 0.03;
    final ring = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < n; i++) {
      final m = circle.members[i];
      final paid = circle.paid.contains('$round|${m.id}');
      final isReceiver = i == round;
      ring.color = isReceiver
          ? AppColors.saffron
          : paid
              ? AppColors.terracotta
              : AppColors.plum.withValues(alpha: 0.16);
      final start = -pi / 2 + rotation + i * 2 * pi / n + gap / 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        2 * pi / n - gap,
        true,
        ring,
      );
    }
    // Donut hole with the receiver's initial.
    canvas.drawCircle(center, radius * 0.42, Paint()..color = AppColors.sand);
    canvas.drawCircle(
      center,
      radius * 0.42,
      Paint()
        ..color = AppColors.terracotta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final receiver = circle.members[round.clamp(0, n - 1)];
    final tp = TextPainter(
      text: TextSpan(
        text: receiver.name.isEmpty ? '?' : receiver.name.characters.first,
        style: (initialStyle ??
                const TextStyle(
                  color: AppColors.plum,
                  fontWeight: FontWeight.w800,
                ))
            .copyWith(fontSize: radius * 0.42),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    // Pointer marking the receiver segment.
    final pointerPaint = Paint()..color = AppColors.plum;
    final tip = Offset(center.dx, 2);
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx - 8, tip.dy)
        ..lineTo(tip.dx + 8, tip.dy)
        ..lineTo(tip.dx, tip.dy + 12)
        ..close(),
      pointerPaint,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.circle != circle ||
        old.round != round ||
        old.rotation != rotation ||
        old.initialStyle != initialStyle;
}
