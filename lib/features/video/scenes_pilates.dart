import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/stickers/food.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

// Pilates (approved by Francisco, 21 Dec 2026): Carriage Glide (free) and
// Hundred Breaths (Pro). The reformer and the dial of a hundred dots are
// shared with the pictures in tool/art/pictures.dart.

/// Slow at both ends, faster than [easeInOut] in the middle.
double _cubic(double x) {
  final v = x.clamp(0.0, 1.0);
  return v < 0.5 ? 4 * v * v * v : 1 - math.pow(-2 * v + 2, 3) / 2;
}

double _ramp(double t, double a, double b) => _cubic((t - a) / (b - a));

/// In from [inA] to [inB], out again before the loop starts over.
double _loopFade(
  double t,
  double inA,
  double inB, [
  double outA = 5.5,
  double outB = 5.9,
]) =>
    math.min(_ramp(t, inA, inB), 1 - _ramp(t, outA, outB));

/// A spring between [x1] and [x2] on [y], [coils] turns.
void _spring(
  SceneCanvas c,
  double x1,
  double x2,
  double y,
  int coils,
  Color color,
) {
  final path = Path()..moveTo(x1, y);
  final n = coils * 2;
  final step = (x2 - x1) / n;
  for (var i = 1; i <= n; i++) {
    final dy = i == n ? 0.0 : (i.isOdd ? -2.6 : 2.6);
    path.lineTo(x1 + step * i, y + dy);
  }
  c.stroke(path, color, 2.4);
}

void _strokeRect(
  SceneCanvas c,
  double x,
  double y,
  double w,
  double h,
  double r,
  Color color,
  double width,
) =>
    c.stroke(
      Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
        ),
      color,
      width,
    );

/// The studio: a window with the morning in it, its light on the floor
/// ([beam] sways it), boards and a plant.
void reformerRoom(SceneCanvas c, {double beam = 0}) {
  const frame = Color(0xFFE2CDB2);
  c
    ..rect(0, 0, 360, 640, const Color(0xFFF1E4D3))
    ..rect(0, 0, 360, 12, const Color(0xFFE6D4BE))
    ..rect(196, 168, 128, 196, frame, r: 4)
    ..rect(204, 176, 112, 180, const Color(0xFFFBEACB))
    ..circle(276, 300, 34, const Color(0xFFFFF4DE))
    ..path(
      'M204 318Q240 300 268 312Q296 322 316 306L316 356L204 356Z',
      const Color(0xFFE9C99A),
    )
    ..rect(257, 176, 6, 180, frame)
    ..rect(204, 262, 112, 6, frame)
    ..shape(
      Path()
        ..moveTo(204 + beam, 356)
        ..lineTo(316 + beam, 356)
        ..lineTo(200 + beam * 2, 474)
        ..lineTo(60 + beam * 2, 474)
        ..close(),
      const Color(0x8CFFF6E4),
    )
    ..rect(0, 472, 360, 168, const Color(0xFFD8B48A));
  for (var i = 0; i < 4; i++) {
    c.rect(0, 500.0 + i * 40, 360, 2, const Color(0xFFC9A177));
  }
  c
    ..rect(0, 470, 360, 6, const Color(0xFFC39A6E))
    ..group(x: -20, () {
      c
        ..rect(18, 404, 30, 68, const Color(0xFFC9775A), r: 6)
        ..path(
          'M33 406Q8 350 22 312Q34 352 33 406Q40 336 66 318Q52 370 33 406 '
          'Q28 360 4 344Q16 384 33 406',
          const Color(0xFF5E8A6C),
        );
    });
}

/// A reformer side on, its carriage's left edge at [cx] (104 in, 168 out).
void reformer(SceneCanvas c, double cx) {
  const wood = Color(0xFFA8754C);
  const pad = Color(0xFFE6B6A2);
  const block = Color(0xFFDDA48E);
  const steel = Color(0xFF3A3A3E);
  const strap = Color(0xFF2A2A2E);
  c
    ..rect(38, 430, 14, 44, const Color(0xFF7A5236), r: 3)
    ..rect(306, 430, 14, 44, const Color(0xFF7A5236), r: 3)
    ..rect(28, 412, 304, 22, wood, r: 7)
    ..rect(28, 412, 304, 6, const Color(0xFFBF8C61), r: 3);
  // The springs stretch as the carriage goes out.
  final coils = (4 + (cx - 60) / 14).round();
  for (final (color, y) in const [
    (Color(0xFFC8553D), 397.0),
    (Color(0xFFE3A93B), 403.0),
    (Color(0xFF3F7FB5), 409.0),
  ]) {
    _spring(c, 60, cx, y, coils, color);
  }
  c
    // Footbar.
    ..rect(52, 336, 8, 78, steel, r: 3)
    ..rect(40, 328, 32, 14, steel, r: 7)
    ..rect(38, 326, 36, 12, pad, r: 6)
    // Carriage, headrest and shoulder blocks.
    ..rect(cx, 390, 134, 22, pad, r: 7)
    ..rect(cx, 390, 134, 6, const Color(0xFFF1CBBB), r: 3)
    ..rect(cx + 4, 378, 30, 14, block, r: 6)
    ..rect(cx + 98, 362, 14, 30, block, r: 5)
    ..rect(cx + 116, 362, 14, 30, block, r: 5)
    // Tower and straps.
    ..rect(316, 318, 8, 96, steel, r: 3)
    ..circle(320, 324, 7, const Color(0xFF58585E))
    ..stroke(
      Path()
        ..moveTo(320, 324)
        ..lineTo(cx + 134, 396),
      strap,
      2,
    )
    ..stroke(
      Path()
        ..moveTo(320, 324)
        ..quadraticBezierTo(314, 350, 304, 356),
      strap,
      2,
    );
  _strokeRect(c, 296, 354, 16, 8, 4, strap, 2.4);
}

/// The Hundred's dial: rings that breathe ([breathe], 1 at rest) and a
/// hundred dots, [lit] of them lit, at [shown] (0 to 1) of their light.
void hundredDial(
  SceneCanvas c, {
  double breathe = 1,
  double lit = 100,
  double shown = 1,
}) {
  final paint = Paint()
    ..shader = const RadialGradient(
      colors: [Color(0xFFC4643F), Color(0xFF9C4630)],
    ).createShader(
      Rect.fromCircle(center: const Offset(180, 288), radius: 420),
    );
  c.canvas.drawRect(const Rect.fromLTWH(0, 0, 360, 640), paint);
  const cream = Color(0xFFFCEBD8);
  for (final (i, r) in const [170.0, 150.0, 96.0, 70.0].indexed) {
    c.stroke(
      Path()
        ..addOval(
          Rect.fromCircle(center: const Offset(180, 300), radius: r * breathe),
        ),
      cream.withValues(alpha: 0.14 + i * 0.04),
      i.isOdd ? 1 : 1.5,
    );
  }
  for (var i = 0; i < 100; i++) {
    final a = -math.pi / 2 + i / 100 * tau;
    final on = (lit - i).clamp(0.0, 1.0) * shown;
    c.circle(
      180 + 124 * math.cos(a),
      300 + 124 * math.sin(a),
      i % 10 == 0 ? 5.2 : 3.6,
      cream.withValues(alpha: 0.22 + 0.78 * on),
    );
  }
}

/// The pill under the reformer: the calories as bananas, then the kcal.
void _foodPill(SceneCanvas c, SceneStats s) {
  final food = surpriseFood(s.calories, Food.values.where((f) => f.free));
  final amount = FoodAmount.of(s.calories, food);
  c
    ..rect(70, 534, 220, 68, const Color(0x8C281A12), r: 34)
    ..text(
      180,
      564,
      26,
      '≈ ${foodAmountText(s.l10n, food, amount)}',
      maxWidth: 196,
    )
    ..text(
      180,
      587,
      14,
      s.l10n.foodKcalBurned(s.caloriesAt(1)),
      weight: FontWeight.w500,
      maxWidth: 196,
    );
}

/// "PILATES · SUNDAY".
String _sportDay(SceneStats s) => '${s.data.sport} · ${s.data.weekday}';

/// The carriage glides out and back twice while the time counts up, then
/// the calories show as food.
void paintCarriageGlide(SceneCanvas c, double t, SceneStats s) {
  final k = (1 - math.cos(tau * t / 3)) / 2;
  reformerRoom(c, beam: 6 * math.sin(tau * t / 6));
  reformer(c, 104 + 64 * k);
  const ink = Color(0xFF3B2F2A);
  c.faded(_loopFade(t, 0.1, 0.5), () {
    c
      ..text(180, 112, 88, timeAt(s.time, _cubic((t - 0.3) / 3.2)), color: ink)
      ..text(
        180,
        142,
        15,
        _sportDay(s),
        weight: FontWeight.w600,
        spacing: 3,
        color: const Color(0xFF7A675B),
      );
  });
  if (s.calories > 0) {
    final p = _loopFade(t, 3.4, 3.9);
    c.faded(p, () => c.group(y: 12 * (1 - p), () => _foodPill(c, s)));
  }
}

/// A hundred breaths light a hundred dots while the rings breathe, then
/// the count turns into the time, with the calories and heart rate under.
void paintHundredBreaths(SceneCanvas c, double t, SceneStats s) {
  final lit = 100 * _cubic((t - 0.3) / 3.6);
  hundredDial(
    c,
    breathe: 1 + 0.06 * math.sin(tau * t / 3),
    lit: lit,
    shown: 1 - _ramp(t, 5.5, 5.9),
  );
  const cream = Color(0xFFFCEBD8);
  const soft = Color(0xFFF6CDB4);
  void centre(String label, String value) => c
    ..text(
      180,
      290,
      13,
      label,
      weight: FontWeight.w600,
      spacing: 3,
      color: soft,
    )
    ..text(180, 342, 66, value, color: cream, maxWidth: 200);
  c
    ..text(180, 78, 34, s.l10n.sceneTheHundred, spacing: 4, color: cream)
    ..text(
      180,
      102,
      13,
      '${s.data.day} · ${s.data.weekday}',
      weight: FontWeight.w500,
      spacing: 2,
      color: soft,
    )
    ..faded(
      _loopFade(t, 0.1, 0.4, 3.9, 4.2),
      () => centre(s.l10n.sceneBreaths, '${lit.round()}'),
    );
  final after = _loopFade(t, 4.1, 4.5);
  c.faded(
    after,
    () => c.group(y: 8 * (1 - after), () => centre(s.data.sport, s.time)),
  );
  final row = [
    if (s.calories > 0) (value: s.caloriesAt(1), label: 'KCAL'),
    ...s.row([Metric.heartRate]),
  ];
  if (row.isEmpty) return;
  c.faded(_loopFade(t, 4, 4.4), () {
    c.rect(40, 516, 280, 96, const Color(0x4D280E06), r: 12);
    statRow(c, 568, row, size: 38, label: 11, spread: 130, color: cream);
  });
}
