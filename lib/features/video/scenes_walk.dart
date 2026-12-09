import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

const List<Metric> _walkStats = [Metric.time, Metric.rate, Metric.heartRate];

// Umbrella Street

const _canopies = [
  (Color(0xFFFF5D73), Color(0xFFD93E58)),
  (Color(0xFFFFC93C), Color(0xFFE5A41E)),
  (Color(0xFF2EC4B6), Color(0xFF1F9E93)),
  (Color(0xFF5B8DEF), Color(0xFF3F6DCB)),
  (Color(0xFFFF9F45), Color(0xFFE07E22)),
  (Color(0xFFB079E8), Color(0xFF8C56C6)),
];

/// An open umbrella 100 wide, hung by its tip at the origin.
void _umbrella(SceneCanvas c, int i, double open) {
  final (color, shade) = _canopies[i % _canopies.length];
  c
    ..line('M0 0V78Q0 88 8 88Q15 88 15 80', const Color(0xFF6B3F2A), 3)
    ..group(
      scaleX: 0.16 + 0.84 * open,
      scaleY: 1.3 - 0.3 * open,
      () => c
        ..path(
          'M-50 44Q-44 4 0 2Q44 4 50 44Q42 35 33 44Q25 35 16 44Q8 35 0 44 '
          'Q-8 35 -16 44Q-25 35 -33 44Q-42 35 -50 44Z',
          color,
        )
        ..path('M-33 44Q-30 10 0 2Q-14 14 -16 44Q-25 35 -33 44Z', shade)
        ..path('M16 44Q14 14 0 2Q30 10 33 44Q25 35 16 44Z', shade),
    )
    ..circle(0, 1, 3, const Color(0xFF6B3F2A));
}

void paintUmbrellaStreet(SceneCanvas c, double t, SceneStats s) {
  final sway = t / 6 * tau;
  // A narrow street, white houses with blue and ochre trim.
  c
    ..rect(0, 0, 360, 640, const Color(0xFF7FD0EE))
    ..path('M0 0V640H110L150 470V210Z', const Color(0xFFC65B4A))
    ..path('M360 0V640H250L210 470V210Z', const Color(0xFF2F7F95))
    ..path('M0 330L150 372V470L110 640H0Z', const Color(0xFFB04C3E))
    ..path('M360 330L210 372V470L250 640H360Z', const Color(0xFF276C80))
    ..rect(150, 300, 60, 172, const Color(0xFFC07A45))
    ..path('M144 300L180 272L216 300Z', const Color(0xFFA84A32))
    ..rect(170, 420, 20, 52, const Color(0xFF7A4A2E), r: 10)
    ..path('M150 470H210L372 640H-12Z', const Color(0xFFD9C0A0));
  // Doors and windows in perspective.
  for (final (side, trim) in const [
    (-1.0, Color(0xFFFFE3B3)),
    (1.0, Color(0xFFD8F3F0)),
  ]) {
    c.canvas
      ..save()
      ..translate(180, 0)
      ..scale(side, 1);
    c
      ..path('M56 246L80 226V292L56 300Z M102 206L146 168V280L102 290Z', trim)
      ..path(
        'M60 250L76 237V289L60 294Z M108 210L140 183V275L108 283Z',
        const Color(0xFF274156),
      )
      // Flowerpots along the wall.
      ..circle(134, 556, 23, const Color(0xFF2E7A50))
      ..circle(116, 566, 15, const Color(0xFF3C9160))
      ..circle(126, 544, 6, const Color(0xFFFF5D73))
      ..circle(142, 552, 6, const Color(0xFFFFC93C))
      ..circle(116, 562, 5, const Color(0xFFFFB7C8))
      ..path('M108 572H156L150 610H114Z', const Color(0xFFE08A4F))
      ..rect(105, 568, 54, 9, const Color(0xFFF2A467), r: 2)
      ..canvas.restore();
  }
  // Cobbles, and the umbrellas' colours moving over them.
  for (var row = 0; row < 8; row++) {
    final y = 478 + row * row * 2.6 + row * 3;
    final half = 30 + (y - 470) * 0.95;
    c.rect(180 - half, y, half * 2, 1.4, const Color(0x55A07A52));
  }
  c.canvas
    ..save()
    ..clipPath(parsePath('M150 470H210L372 640H-12Z'));
  for (var i = 0; i < 10; i++) {
    final y = 486 + i * 17.0;
    c.ellipse(
      180 + (i.isEven ? -1 : 1) * (14 + i * 7) + math.sin(sway + i) * 8,
      y,
      14 + i * 4.4,
      5 + i * 1.3,
      _canopies[i % 6].$1.withValues(alpha: 0.5),
    );
  }
  c.canvas.restore();

  // Rows of umbrellas from the far end to overhead, opening in turn.
  for (final (row, y, k, n) in const [
    (0, 246.0, 0.2, 4),
    (1, 204.0, 0.36, 4),
    (2, 138.0, 0.62, 4),
    (3, 30.0, 1.06, 4),
  ]) {
    final width = n * 96 * k;
    c.stroke(
      Path()
        ..moveTo(180 - width * 0.62, y - 10 * k)
        ..quadraticBezierTo(180, y + 10 * k, 180 + width * 0.62, y - 10 * k),
      const Color(0xFF5A4A52),
      0.8 + k,
    );
    for (var i = 0; i < n; i++) {
      final from = 0.1 + row * 0.35 + i * 0.12;
      final q = span(t, from, from + 0.5);
      // A little past open, then back.
      final open = easeOut(q) + math.sin(q * math.pi) * 0.12;
      c.group(
        () => _umbrella(c, i + row * 2, open),
        x: 180 + (i - (n - 1) / 2) * 96 * k,
        y: y,
        turn: math.sin(sway * 2 + i * 1.3 + row) * 5,
        scaleX: k,
      );
    }
  }
  caption(c, 324, s.l10n.sceneWalked(s.unit));
  figure(c, 458, 172, s.distanceAt(easeOut(span(t, 0.4, 3.2))));
  c.faded(
    span(t, 3, 3.6),
    () {
      final row = s.row(_walkStats);
      if (c.figures) c.rect(16, 474, 328, 62, const Color(0xE6274156), r: 14);
      statRow(c, 509, row);
    },
  );
}

// Summer Pier

void _gull(SceneCanvas c, double x, double y, double k, double flap) =>
    c.group(x: x, y: y, scaleX: k, scaleY: k.abs(), () {
      final lift = math.sin(flap) * 20;
      c
        ..shape(
          Path()
            ..moveTo(-4, 0)
            ..quadraticBezierTo(-26, -20 - lift * 0.4, -58, -8 - lift)
            ..quadraticBezierTo(-30, -6 - lift * 0.2, 4, 10)
            ..close(),
          const Color(0xFFDCE7EE),
        )
        ..path(
          'M-22 4Q0 -10 24 -2L36 2L24 6Q2 16 -22 4L-38 10L-34 2Z',
          Colors.white,
        )
        ..path('M33 0L43 3L33 6Z', const Color(0xFFF59A1F))
        ..circle(27, 0, 1.6, const Color(0xFF23324A))
        ..shape(
          Path()
            ..moveTo(-6, 2)
            ..quadraticBezierTo(0, -30 - lift * 0.5, 34, -26 - lift)
            ..quadraticBezierTo(20, -10 - lift * 0.2, 14, 4)
            ..close(),
          Colors.white,
        );
    });

void paintSummerPier(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF19A7C4))
    ..rect(0, 170, 360, 350, const Color(0xFF4CC1CF))
    ..rect(0, 300, 360, 220, const Color(0xFF8FDACF))
    ..rect(0, 410, 360, 110, const Color(0xFFFCE5A8));
  for (final (x, y, w) in const [
    (30.0, 290.0, 90.0),
    (250.0, 322.0, 120.0),
    (-40.0, 372.0, 110.0),
  ]) {
    final at = x + math.sin(t / 6 * tau) * 10;
    c
      ..rect(at, y, w, 14, const Color(0xCCFFFFFF), r: 7)
      ..rect(at + 18, y - 9, w * 0.5, 14, const Color(0xCCFFFFFF), r: 7);
  }
  // The sea, glittering.
  c
    ..rect(0, 486, 360, 154, const Color(0xFF127C9C))
    ..rect(0, 486, 360, 30, const Color(0xFF2397AF));

  // The big wheel: one fifth of a turn per loop of 10 cabins, twice.
  const hub = Offset(178, 382);
  const r = 98.0;
  final turn = t / 6 * 72;
  const steel = Color(0xFFFFFFFF);
  c
    ..line('M178 382L126 484M178 382L230 484', const Color(0xFFE9F4F4), 8)
    ..group(x: hub.dx, y: hub.dy, turn: turn, () {
      final spokes = Path();
      for (var i = 0; i < 10; i++) {
        final a = i * tau / 10;
        spokes
          ..moveTo(0, 0)
          ..lineTo(math.cos(a) * r, math.sin(a) * r);
      }
      c
        ..stroke(spokes, steel, 2)
        ..stroke(
          Path()
            ..addOval(Rect.fromCircle(center: Offset.zero, radius: r))
            ..addOval(Rect.fromCircle(center: Offset.zero, radius: r - 13)),
          steel,
          3.4,
        );
    })
    ..circle(hub.dx, hub.dy, 11, const Color(0xFFFF5D73))
    ..circle(hub.dx, hub.dy, 5, Colors.white);
  for (var i = 0; i < 10; i++) {
    final a = i * tau / 10 + turn * math.pi / 180;
    final color = const [
      Color(0xFFFF5D73),
      Color(0xFFFFC93C),
      Color(0xFF3F6DCB),
      Color(0xFFFF9F45),
      Color(0xFF8C56C6),
    ][i % 5];
    c.group(
      x: hub.dx + math.cos(a) * r,
      y: hub.dy + math.sin(a) * r,
      turn: math.sin(t / 6 * tau * 2 + i) * 5,
      () => c
        ..path('M-12 8H12L9 24H-9Z', color)
        ..path('M-14 3Q0 -10 14 3Z', color)
        ..line('M-11 3V9M11 3V9', color, 2),
    );
  }

  // The pier: deck, rail, legs, kiosks.
  const wood = Color(0xFF8A4B32);
  for (var i = 0; i < 9; i++) {
    c.rect(i * 44.0 - 6, 500, 9, 92, const Color(0xFF5E2F25));
  }
  c
    ..line(
      'M0 506L88 572M88 506L0 572M88 506L176 572M176 506L88 572 '
      'M176 506L264 572M264 506L176 572M264 506L352 572M352 506L264 572',
      const Color(0xFF5E2F25),
      3,
    )
    ..rect(0, 480, 360, 22, wood)
    ..rect(0, 480, 360, 6, const Color(0xFFB76C45))
    // Ice cream kiosk.
    ..rect(16, 426, 74, 56, const Color(0xFFFFF4E0))
    ..rect(26, 444, 54, 22, const Color(0xFF23586B), r: 2)
    ..path('M8 430L20 406H86L98 430Z', const Color(0xFFFF5D73));
  for (var i = 0; i < 3; i++) {
    c.group(
      () => c.path('M0 0L4 -24H15L14 0Z', Colors.white),
      x: 22.0 + i * 26,
      y: 430,
    );
  }
  c
    ..path('M46 392L53 406L60 392Z', const Color(0xFFD99A4A))
    ..circle(53, 387, 9, const Color(0xFFFFB7C8))
    ..rect(280, 436, 64, 46, const Color(0xFFFFC93C))
    ..path('M272 438L312 408L352 438Z', const Color(0xFF3F6DCB))
    ..rect(300, 452, 24, 30, const Color(0xFF23586B), r: 12)
    ..line('M312 408V390', const Color(0xFF3F6DCB), 2.4)
    ..group(
      x: 312,
      y: 390,
      () => c.shape(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(12, 4 + math.sin(t * 6) * 4, 24, 5)
          ..lineTo(0, 12)
          ..close(),
        const Color(0xFFFF5D73),
      ),
    );
  for (var i = 0; i < 46; i++) {
    final y = 512 + noise(i) * 122;
    final on = math.sin(t / 6 * tau * (2 + i % 3) + i * 2.4);
    if (on < -0.2) continue;
    final w = (8 + 24 * noise(i + 9)) * (0.4 + 0.6 * on.abs());
    c.rect(
      noise(i + 70) * 380 - 10 - w / 2,
      y,
      w,
      2.6,
      i % 3 == 0 ? const Color(0xFFFFE9A8) : const Color(0xFF6BD0DA),
      r: 1.3,
    );
  }

  caption(c, 78, s.l10n.sceneWalked(s.unit));
  figure(c, 208, 168, s.distanceAt(easeOut(span(t, 0.3, 3.2))));
  c.faded(span(t, 3, 3.6), () => statRow(c, 248, s.row(_walkStats)));
  _gull(c, 380 - t * 62, 296 + math.sin(t) * 8, -0.62, t * 8);
  _gull(c, -120 + t * 74, 330 + math.sin(t + 2) * 8, 0.5, t * 9 + 1);
  // A kite sails across the figure, up into the corner.
  final fly = easeInOut(span(t, 0, 4));
  final kite = Offset(
    lerp(-50, 318, fly) + math.sin(t / 6 * tau * 2) * 6,
    lerp(260, 62, fly) + math.sin(t / 6 * tau * 3) * 7,
  );
  final tail = Path()..moveTo(0, 34);
  for (var i = 1; i <= 24; i++) {
    tail.lineTo(-i * 2.6, 34 + i * 2.4 + math.sin(i / 3 - t * 7) * i * 0.28);
  }
  c.group(
    x: kite.dx,
    y: kite.dy,
    turn: 24 + math.sin(t * 3) * 7,
    () => c
      ..stroke(tail, const Color(0xFFFFC93C), 3)
      ..path('M0 -36L25 -6L0 34Z', const Color(0xFFD93E58))
      ..path('M0 -36L-25 -6L0 34Z', const Color(0xFFFF5D73))
      ..path('M-25 -6H25L0 34Z', const Color(0x66FFC93C)),
  );
}

// Lavender Sunset

/// A butterfly about 30 across, wings at [open] (0 shut, 1 flat).
void _butterfly(SceneCanvas c, Color color, double open) {
  for (final side in const [-1.0, 1.0]) {
    c.group(
      scaleX: side * (0.2 + 0.8 * open),
      scaleY: 1,
      () => c
        ..path('M0 0Q6 -18 18 -15Q22 -2 0 2Z', color)
        ..path('M0 1Q16 2 13 12Q6 16 0 4Z', color.withValues(alpha: 0.75)),
    );
  }
  c.line('M0 -6V7', const Color(0xFF3A1D46), 2);
}

void paintLavenderSunset(SceneCanvas c, double t, SceneStats s) {
  const horizon = 392.0;
  final set = easeInOut(span(t, 0, 5.6));
  // The sky deepens as the sun goes down.
  Color dusk(int from, int to) => Color.lerp(Color(from), Color(to), set)!;
  final sun = lerp(318, 372, set);
  c
    ..rect(0, 0, 360, 640, dusk(0xFFE8785A, 0xFF8E3B78))
    ..rect(0, 120, 360, 300, dusk(0xFFEF8A59, 0xFFBC4A74))
    ..rect(0, 226, 360, 200, dusk(0xFFF59E5C, 0xFFE4685F))
    ..rect(0, 316, 360, 100, dusk(0xFFFBB965, 0xFFF79356))
    ..circle(180, sun, 92, const Color(0x40FFE2A0))
    ..circle(180, sun, 68, const Color(0xFFFFD27A))
    ..circle(180, sun, 52, const Color(0xFFFFEDB5));
  // Long clouds across it.
  for (final (x, y, w) in const [
    (30.0, 296.0, 130.0),
    (214.0, 322.0, 150.0),
    (84.0, 346.0, 110.0),
    (-40.0, 270.0, 100.0),
    (290.0, 280.0, 110.0),
  ]) {
    c.rect(x + t * 5 - 14, y, w, 7, dusk(0xFFF28466, 0xFFC7506E), r: 3.5);
  }
  c
    ..path(
      'M0 400V368Q60 338 120 364Q170 384 220 366Q290 336 360 362V400Z',
      dusk(0xFFB0567A, 0xFF74366F),
    )
    ..path(
      'M0 400V384Q90 366 180 386T360 378V400Z',
      dusk(0xFF8A4272, 0xFF592A62),
    )
    // A farmhouse and its cypresses.
    ..rect(268, 366, 40, 24, const Color(0xFF4A2456))
    ..path('M262 367L275 354H301L314 367Z', const Color(0xFF3A1B48))
    ..rect(276, 374, 7, 8, const Color(0xFFFFD27A))
    ..rect(292, 374, 7, 8, const Color(0xFFFFD27A));
  for (final (x, h) in const [(252.0, 46.0), (324.0, 54.0), (337.0, 40.0)]) {
    c.group(
      () => c.path('M0 0Q-9 -16 0 -50Q9 -16 0 0Z', const Color(0xFF3A1B48)),
      x: x,
      y: 391,
      scaleX: h / 50,
    );
  }

  // The field: rows running to the horizon, walked through.
  double near(double z) => math.pow(z, 2.3).toDouble();
  double y(double z) => horizon + 262 * near(z);
  c
    ..rect(0, horizon, 360, 250, const Color(0xFF5B2F6E))
    ..path('M176 392H184L262 640H98Z', const Color(0xFFD98A62))
    ..path('M179 392H181L206 640H154Z', const Color(0xFFEBA271));
  for (final side in const [-1, 1]) {
    // Outer rows first, so the inner ones stand in front.
    for (var row = 5; row >= 0; row--) {
      double x(double z) =>
          180 + side * (5 + row * 7 + (112 + row * 118) * near(z));
      final tone =
          row.isEven ? const Color(0xFF7D4BB0) : const Color(0xFF6C3DA0);
      // 18 tufts pass each row in 6 seconds, so the walk loops.
      for (var k = 0; k < 12; k++) {
        final z = (k + (t / 6 * 18) % 1) / 12 + 0.02;
        final size = 2.4 + 46 * near(z);
        final at = Offset(x(z), y(z));
        if (at.dx < -70 || at.dx > 430) continue;
        c
          ..circle(at.dx, at.dy - size * 0.32, size, tone)
          ..ellipse(
            at.dx - side * size * 0.24,
            at.dy - size * 0.78,
            size * 0.66,
            size * 0.44,
            const Color(0xFFA774DB),
          );
      }
    }
  }
  // Stems close to the eye, leaning in the wind.
  for (var i = 0; i < 18; i++) {
    final left = i < 9;
    final at = left ? i * 13.0 - 8 : 368 - (i - 9) * 13.0;
    final inner = left ? i / 9 : (i - 9) / 9;
    final h = 170 - inner * 104 + noise(i) * 24;
    c.group(
      x: at,
      y: 654,
      turn: math.sin(t / 6 * tau * 2 + i * 0.5) * 4 + (left ? 3 : -3),
      () {
        c.rect(-1.5, -h, 3, h, const Color(0xFF3E5A45));
        for (var b = 0; b < 7; b++) {
          final w = 8.5 - b * 0.8;
          c
            ..ellipse(
              -w * 0.55,
              -h + 46 - b * 8,
              w * 0.8,
              5.4,
              const Color(0xFF8C57C4),
            )
            ..ellipse(
              w * 0.55,
              -h + 46 - b * 8,
              w * 0.8,
              5.4,
              const Color(0xFFB583E8),
            );
        }
      },
    );
  }

  caption(c, 82, s.l10n.sceneWalked(s.unit));
  figure(c, 212, 172, s.distanceAt(easeOut(span(t, 0.3, 3.2))));
  c.faded(
    span(t, 3, 3.6),
    () => statRow(
      c,
      260,
      s.row([Metric.time, Metric.rate, Metric.heartRate]),
    ),
  );
  // Swallows far off; butterflies near, one across the figure.
  for (var i = 0; i < 4; i++) {
    final wing = math.sin(t * 9 + i * 2) * 4;
    c.group(
      x: 400 - ((t * 46 + i * 34) % 460),
      y: 290 + i * 9 + math.sin(t * 1.5 + i) * 8,
      () => c.stroke(
        Path()
          ..moveTo(-9, -wing)
          ..quadraticBezierTo(-4, -4, 0, 0)
          ..quadraticBezierTo(4, -4, 9, -wing),
        const Color(0xFF4A2456),
        2,
      ),
    );
  }
  for (final (i, color, k) in const [
    (0, Color(0xFFFFD23F), 1.5),
    (1, Color(0xFFFFF4E0), 1.1),
    (2, Color(0xFF7FE0E8), 1.2),
  ]) {
    final fly = easeInOut(span(t, 0.1 + i * 0.2, 4.2));
    final at = [
      Offset(lerp(-30, 322, fly), lerp(420, 70, fly)),
      Offset(lerp(400, 74, fly), lerp(380, 462, fly)),
      Offset(lerp(-40, 272, fly), lerp(560, 474, fly)),
    ][i];
    c.group(
      () => _butterfly(c, color, math.sin(t * 13 + i * 2).abs()),
      x: at.dx + math.sin(t * 2.6 + i) * 10,
      y: at.dy + math.cos(t * 3.4 + i * 2) * 10,
      turn: 18 + math.sin(t * 2 + i) * 16,
      scaleX: k,
    );
  }
}
