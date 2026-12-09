import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

/// Calories counting up, then heart rate; each only if the workout has it.
void _effort(
  SceneCanvas c,
  double y,
  SceneStats s,
  double p, {
  Color color = Colors.white,
}) =>
    statRow(
      c,
      y,
      [
        if (s.calories > 0) (value: s.caloriesAt(p), label: 'KCAL'),
        ...s.row([Metric.heartRate]),
      ],
      size: 46,
      label: 13,
      spread: 140,
      color: color,
    );

// Kettle Swing

/// A kettlebell hung by its handle at the origin.
void _kettlebell(SceneCanvas c, {double alpha = 1}) {
  Color a(int rgb) => Color(rgb).withValues(alpha: alpha);
  c
    ..line('M-34 62Q-46 4 -20 2H20Q46 4 34 62', a(0xFF17233F), 17)
    ..circle(0, 104, 64, a(0xFF17233F));
  if (alpha < 1) return;
  c
    ..rect(-38, 160, 76, 10, const Color(0xFF17233F), r: 4)
    ..line('M-30 20Q-34 8 -18 6H2', const Color(0xFF4A608F), 4)
    ..canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, 104), radius: 51),
      math.pi * 1.02,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 7
        ..color = const Color(0xFF3B5080),
    )
    ..circle(0, 108, 33, const Color(0xFF2EC4B6))
    ..circle(0, 108, 24, const Color(0xFF17233F))
    ..path('M3 92L-9 111H-1L-4 125L9 105H1Z', const Color(0xFF2EC4B6));
}

void paintKettleSwing(SceneCanvas c, double t, SceneStats s) {
  // Four full swings; loops.
  final a = t / 6 * tau * 4;
  double angle(double a) => math.sin(a) * 104;
  final low = math.pow(math.cos(a).abs(), 10).toDouble();
  c
    ..rect(0, 0, 360, 640, const Color(0xFFF2603C))
    ..circle(180, 262, 262 + low * 8, const Color(0xFFF7784A))
    ..circle(180, 262, 186 + low * 10, const Color(0xFFFB935A));
  // Sun through the gym's blinds.
  for (var i = 0; i < 6; i++) {
    c.group(
      () => c.rect(0, 0, 18, 760, const Color(0x14FFFFFF)),
      x: 40.0 + i * 70,
      y: -40,
      turn: 24,
    );
  }
  c
    ..rect(0, 568, 360, 72, const Color(0xFF8C2A33))
    ..rect(0, 568, 360, 6, const Color(0xFFB53B3D))
    ..ellipse(
      180 + math.sin(a) * 130,
      592,
      64 - math.sin(a).abs() * 26,
      8,
      const Color(0x55300A18),
    );

  caption(c, 120, s.l10n.sceneWorkoutTime);
  c.group(
    () => figure(
      c,
      0,
      150,
      timeAt(s.time, easeOut(span(t, 0.2, 3.3))),
      x: -4,
      maxWidth: 312,
    ),
    x: 180,
    y: 246,
    scaleX: 1 + low * 0.035,
  );
  c.faded(
    span(t, 3.1, 3.6),
    () => _effort(c, 308, s, easeOut(span(t, 3.1, 4.2))),
  );

  // The bell on its arc, with the blur it leaves.
  void bell(double at, double alpha) => c.group(
        x: 180,
        y: 250,
        turn: -angle(at),
        () => c.group(() => _kettlebell(c, alpha: alpha), y: 130),
      );
  bell(a - 0.3, 0.1);
  bell(a - 0.15, 0.18);
  bell(a, 1);
}

// Eight Stations

/// The kit of a station race, each standing on y = 0, about 200 wide.
void _station(SceneCanvas c, int i, double t) {
  const steel = Color(0xFFD7E3EE);
  const dark = Color(0xFF0B1B26);
  const hot = Color(0xFFFF6B4A);
  const lime = Color(0xFFC8F169);
  switch (i) {
    case 0: // Ski machine: tower, flywheel, two handles pulled down.
      final pull = (math.sin(t * 9) + 1) * 34;
      c
        ..rect(-52, -10, 104, 10, dark, r: 4)
        ..rect(-12, -210, 24, 204, steel, r: 6)
        ..line('M-30 -196V-120M30 -196V-120', dark, 2.5);
      wheel(c, 0, -186, 34, t * 500, tyre: 10, tyreColor: dark, rim: hot);
      c
        ..rect(-36, -130 + pull, 12, 26, hot, r: 5)
        ..rect(24, -130 + pull, 12, 26, hot, r: 5)
        ..rect(-16, -120, 32, 24, dark, r: 5);
    case 1: // Sled with plates.
      c
        ..path('M-92 0Q-104 -2 -104 -16H96V0Z', steel)
        ..rect(-60, -120, 11, 106, steel, r: 4)
        ..rect(50, -120, 11, 106, steel, r: 4);
      for (var k = 0; k < 4; k++) {
        c.rect(-40, -36.0 - k * 19, 80, 16, k.isEven ? hot : lime, r: 5);
      }
    case 2: // Sled on a rope.
      c
        ..path('M-96 0Q-108 -2 -108 -16H70V0Z', steel)
        ..rect(-70, -34, 100, 17, lime, r: 5)
        ..rect(-62, -54, 84, 17, hot, r: 5)
        ..line(
          'M70 -12Q92 0 116 -4Q140 -10 150 -3Q140 6 122 2',
          const Color(0xFFE9C893),
          8,
        );
    case 3: // Broad jumps: hurdles of light on the floor.
      for (var k = 0; k < 3; k++) {
        c
          ..rect(-96.0 + k * 72, -10, 50, 10, lime, r: 4)
          ..stroke(
            Path()
              ..moveTo(-72.0 + k * 72, -22)
              ..quadraticBezierTo(-36.0 + k * 72, -110, k * 72.0, -22),
            k.isEven ? hot : steel,
            5,
          );
      }
    case 4: // Rower.
      final slide = math.sin(t * 6) * 24;
      c
        ..line('M-100 -34L112 -22', steel, 10)
        ..line('M96 -22V0M-92 -30V0', dark, 9)
        ..rect(8 + slide, -46, 44, 12, dark, r: 6);
      wheel(c, -78, -52, 40, t * 500, tyre: 11, tyreColor: dark, rim: lime);
      c
        ..stroke(
          Path()
            ..moveTo(-52, -62)
            ..lineTo(2 + slide, -70),
          steel,
          2.5,
        )
        ..rect(0 + slide, -84, 8, 28, hot, r: 4)
        ..line('M-70 -90L-52 -124', dark, 6)
        ..rect(-66, -142, 34, 24, dark, r: 4);
    case 5: // Farmer's carry: two kettlebells.
      for (final x in const [-54.0, 54.0]) {
        c.group(
          () => _kettlebell(c),
          x: x,
          y: -118 + math.sin(t * 8).abs() * -6,
          scaleX: 0.7,
        );
      }
    case 6: // Sandbag.
      c
        ..path(
          'M-98 -16Q-108 -60 -70 -66Q0 -78 70 -66Q108 -60 98 -16Q90 0 60 0H-60 '
          'Q-90 0 -98 -16Z',
          hot,
        )
        ..path(
          'M-98 -16Q0 -2 98 -16Q90 0 60 0H-60Q-90 0 -98 -16Z',
          const Color(0xFFC9452A),
        )
        ..line('M-40 -68Q-34 -96 0 -96Q34 -96 40 -68', dark, 8)
        ..rect(-62, -70, 10, 69, dark)
        ..rect(52, -70, 10, 69, dark);
    case 7: // Wall ball, up to the target and back.
      final q = (t * 1.1) % 1;
      final y = -34 - 4 * q * (1 - q) * 96;
      c
        ..rect(62, -170, 14, 170, steel, r: 4)
        ..group(
          x: 62,
          y: -134,
          scaleX: 0.42,
          scaleY: 1,
          () => c
            ..circle(0, 0, 34, hot)
            ..circle(0, 0, 22, Colors.white)
            ..circle(0, 0, 10, hot),
        )
        ..ellipse(4, 0, 30, 5, const Color(0x66000000))
        ..circle(4 + math.sin(q * math.pi) * 22, y, 34, lime)
        ..canvas.drawArc(
          Rect.fromCircle(
            center: Offset(4 + math.sin(q * math.pi) * 22, y),
            radius: 22,
          ),
          0.4 + q * 4,
          2.2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = dark,
        );
  }
}

void paintEightStations(SceneCanvas c, double t, SceneStats s) {
  // Station by station, half a second each, stopping at the eighth.
  final raw = (span(t, 0.15, 4.05) * 7.0).clamp(0.0, 7.0);
  final at = raw.floor() + easeInOut(raw - raw.floor());
  final done = (at + 0.5).floor();
  const lime = Color(0xFFC8F169);
  c
    ..rect(0, 0, 360, 640, const Color(0xFF0E3B4C))
    ..rect(0, 0, 360, 130, const Color(0xFF0B2F3E));
  // The hall: trusses, banners, beams of light.
  for (var i = 0; i < 12; i++) {
    final x = i * 120 - (at * 72) % 120 - 60;
    c.group(
      () => c
        ..line(
          'M0 24H120M0 52H120M0 52L30 24L60 52L90 24L120 52',
          const Color(0xFF1C5568),
          4,
        )
        ..path('M44 56H76L130 480H-10Z', const Color(0x12D9FBFF))
        ..rect(48, 50, 24, 9, const Color(0xFFE6FBFF), r: 3),
      x: x,
    );
  }
  // Eight lamps: one for each station done.
  for (var i = 0; i < 8; i++) {
    final x = 40.0 + i * 40;
    final lit = i < done || (i == 7 && at >= 7);
    if (lit) c.circle(x, 94, 19, const Color(0x33C8F169));
    c
      ..circle(x, 94, 13, lit ? lime : const Color(0xFF164A5C))
      ..text(
        x,
        100,
        17,
        '${i + 1}',
        weight: FontWeight.w800,
        color: lit ? const Color(0xFF0B2F3E) : const Color(0xFF4F8294),
      );
  }
  caption(c, 168, s.l10n.sceneWorkoutTime);
  figure(c, 290, 150, timeAt(s.time, easeInOut(span(t, 0.15, 4.05))));

  // The lane.
  c
    ..rect(0, 556, 360, 84, const Color(0xFF2B7A78))
    ..rect(0, 556, 360, 7, lime);
  for (var i = 0; i < 12; i++) {
    final x = i * 60 - (at * 300) % 60 - 60;
    c.group(
      () => c.path('M0 0H26L10 22H-16Z', const Color(0xFF358C88)),
      x: x + 20,
      y: 588,
    );
  }
  for (var i = 0; i < 8; i++) {
    final x = 180 + (i - at) * 300;
    if (x < -180 || x > 540) continue;
    c.group(x: x, y: 558, scaleX: 1.02, () => _station(c, i, t));
  }
  c.faded(span(t, 4.1, 4.5), () {
    _effort(c, 338, s, easeOut(span(t, 4.1, 5)));
  });
}

// Round One

/// A boxing glove, knuckles to the right, wrist at the origin.
void _glove(SceneCanvas c, Color color, Color shade) => c
  ..rect(-150, -24, 120, 48, const Color(0xFF23262F), r: 8)
  ..rect(-46, -32, 34, 64, Colors.white, r: 8)
  ..path(
    'M-16 -34Q20 -62 62 -54Q104 -44 104 0Q104 42 62 48Q20 52 -16 34Z',
    color,
  )
  ..path('M-16 34Q20 52 62 48Q100 42 104 6Q80 30 40 26Q10 24 -16 12Z', shade)
  ..path('M6 -42Q34 -70 64 -52Q74 -32 48 -26Q22 -20 6 -42Z', shade)
  ..line('M66 -38Q84 -34 88 -14', const Color(0x80FFFFFF), 5);

void paintRoundOne(SceneCanvas c, double t, SceneStats s) {
  const hits = [0.55, 1.05, 1.4, 2.0, 2.3, 2.6, 3.2];
  var swing = 0.0;
  var shake = 0.0;
  for (final (i, h) in hits.indexed) {
    if (t < h) continue;
    final age = t - h;
    final side = i.isEven ? 1 : -1;
    swing -= side * math.sin(age * 7) * 9 * math.exp(-age * 1.9);
    shake = math.max(shake, 1 - age / 0.22);
  }
  // It never hangs quite still.
  swing += math.sin(t / 6 * tau) * 1.2;

  c
    ..rect(0, 0, 360, 640, const Color(0xFF1E2A78))
    ..path('M130 -10H230L372 560H-12Z', const Color(0xFF2B3AA0))
    ..path('M152 -10H208L286 560H74Z', const Color(0xFF3B4DC4))
    ..rect(0, 520, 360, 120, const Color(0xFFE9E4DA))
    ..rect(0, 520, 360, 8, Colors.white)
    ..ellipse(180, 570, 110, 14, const Color(0xFFC4BCB0));
  // The ring's ropes and posts.
  for (final (y, color) in const [
    (404.0, Color(0xFFE5484D)),
    (446.0, Colors.white),
    (488.0, Color(0xFF38B6FF)),
  ]) {
    c.rect(0, y, 360, 7, color);
  }
  c
    ..rect(-6, 384, 30, 150, const Color(0xFFE5484D), r: 6)
    ..rect(336, 384, 30, 150, const Color(0xFF38B6FF), r: 6);

  // The bag on its chain.
  c.group(x: 180, y: -20, turn: swing, () {
    c
      ..line('M0 0V64M0 60L-44 108M0 60L44 108', const Color(0xFFB9C4D6), 5)
      ..rect(-62, 104, 124, 416, const Color(0xFFB8283C), r: 24)
      ..rect(-62, 104, 34, 416, const Color(0xFFD13A4C), r: 17)
      ..rect(28, 104, 34, 416, const Color(0xFF8E1A30), r: 17)
      ..rect(-62, 138, 124, 11, const Color(0xFF6E1226))
      ..rect(-62, 476, 124, 11, const Color(0xFF6E1226));
  });

  final jolt = math.max<double>(0, shake);
  c.group(
    x: 180 + math.sin(t * 90) * 7 * jolt,
    y: 270 + math.cos(t * 70) * 5 * jolt,
    turn: math.sin(t * 60) * 1.6 * jolt,
    scaleX: 1 + jolt * 0.05,
    () {
      caption(c, -128, s.l10n.sceneWorkoutTime, x: 0);
      figure(
        c,
        0,
        154,
        timeAt(s.time, easeOut(span(t, 0.5, 3.3))),
        x: -4,
      );
    },
  );
  c.faded(
    span(t, 3.5, 4),
    () => _effort(c, 334, s, easeOut(span(t, 3.5, 4.6))),
  );

  // Gloves jab in from the sides; a burst where they land.
  for (final (i, h) in hits.indexed) {
    final age = t - h;
    if (age < -0.16 || age > 0.42) continue;
    final reach = age < 0
        ? easeInOut(span(age, -0.16, 0))
        : 1 - easeInOut(span(age, 0.04, 0.42));
    final left = i.isEven;
    final y = 350.0 + (i % 3) * 34;
    if (age >= 0 && age < 0.22) {
      final q = age / 0.22;
      final burst = Path();
      for (var k = 0; k < 16; k++) {
        final r = (k.isEven ? 66 : 32) * (0.5 + 0.7 * q);
        final o = Offset(
          math.cos(k * tau / 16) * r,
          math.sin(k * tau / 16) * r,
        );
        k == 0 ? burst.moveTo(o.dx, o.dy) : burst.lineTo(o.dx, o.dy);
      }
      c.group(
        () => c.shape(
          burst..close(),
          const Color(0xFFFFD23F).withValues(alpha: 1 - q * 0.8),
        ),
        x: left ? 130 : 230,
        y: y,
        turn: i * 20,
      );
    }
    c.group(
      () => left
          ? _glove(c, const Color(0xFFFFD23F), const Color(0xFFE0A91C))
          : _glove(c, const Color(0xFF2EC4B6), const Color(0xFF1F9A90)),
      x: left ? lerp(-130, 34, reach) : lerp(490, 326, reach),
      y: y,
      scaleX: left ? 1 : -1,
      scaleY: 1,
    );
  }

  // The bell ends the round.
  final ring = t > 3.5 ? math.exp(-(t - 3.5) * 0.9) : 0.0;
  c.group(x: 316, y: 44, () {
    for (var k = 0; k < 2 && ring > 0.12; k++) {
      final q = ((t - 3.5) * 1.6 + k / 2) % 1;
      c.canvas.drawCircle(
        const Offset(0, 14),
        26 + q * 34,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Color.fromRGBO(255, 210, 63, (1 - q) * ring),
      );
    }
    c.group(
      turn: math.sin(t * 34) * 13 * ring,
      () => c
        ..path('M-24 26Q-22 -10 0 -10Q22 -10 24 26Z', const Color(0xFFFFD23F))
        ..rect(-28, 24, 56, 7, const Color(0xFFE0A91C), r: 3)
        ..circle(0, 35, 5, const Color(0xFFE0A91C))
        ..circle(0, -12, 5, const Color(0xFFB9C4D6)),
    );
  });
}

// Battle Ropes

void paintBattleRopes(SceneCanvas c, double t, SceneStats s) {
  const violet = Color(0xFF3B1F6B);
  const lime = Color(0xFFD4F25A);
  // Flat out, easing after the time is in, never quite still.
  final power =
      lerp(1, 0.66, easeInOut(span(t, 3, 4.4))) * easeOut(span(t, 0, 0.4));
  c
    ..rect(0, 0, 360, 640, violet)
    ..rect(0, 0, 360, 366, const Color(0xFF4C2A87));
  // High windows with the evening in them.
  for (var i = 0; i < 4; i++) {
    c
      ..rect(14 + i * 86, 300, 72, 46, const Color(0xFFFF8A5C), r: 3)
      ..rect(14 + i * 86, 324, 72, 22, const Color(0xFFFFB86B), r: 3)
      ..rect(48 + i * 86, 300, 4, 46, const Color(0xFF4C2A87));
  }
  c
    ..rect(0, 366, 360, 274, const Color(0xFF2A1550))
    ..path('M150 366H210L420 640H-60Z', const Color(0xFF351C63))
    ..rect(0, 362, 360, 6, const Color(0xFF6B45AE));
  for (final y in const [392.0, 430.0, 486.0, 566.0]) {
    c.rect(0, y, 360, 2, const Color(0xFF44287A));
  }

  caption(c, 92, s.l10n.sceneWorkoutTime);
  figure(c, 216, 152, timeAt(s.time, easeOut(span(t, 0.3, 3.2))));
  c.faded(
    span(t, 3.2, 3.7),
    () => _effort(c, 268, s, easeOut(span(t, 3.2, 4.3)), color: lime),
  );

  // The anchor.
  c
    ..rect(156, 372, 48, 22, const Color(0xFF15092E), r: 5)
    ..circle(180, 383, 7, const Color(0xFFB9A6E0));

  // Each rope: waves run from the hands (near) to the anchor (far).
  for (final side in const [-1.0, 1.0]) {
    final points = <Offset>[];
    final widths = <double>[];
    final floor = <Offset>[];
    for (var i = 0; i <= 70; i++) {
      final z = i / 70; // 0 at the anchor, 1 at the hands.
      final depth = math.pow(z, 1.7).toDouble();
      final ground = 386 + 330 * depth;
      final x = 180 + side * (8 + 118 * depth);
      final wave = math.sin(
        z * 12 + t / 6 * tau * 12 + (side > 0 ? math.pi : 0),
      );
      // The hands are out of the picture.
      final held = 1 - easeInOut(span(z, 0.82, 1));
      final lift =
          (wave + 1) * (12 + 120 * depth) * power * (0.3 + 0.7 * z) * held;
      points.add(
        Offset(x + math.cos(z * 9 + t * 8) * 8 * depth * power, ground - lift),
      );
      floor.add(Offset(x, ground + 4));
      widths.add(4 + 21 * depth);
    }
    for (var i = 0; i < 70; i++) {
      c.canvas.drawLine(
        floor[i],
        floor[i + 1],
        Paint()
          ..strokeWidth = widths[i] * 0.8
          ..color = const Color(0xFF1B0C3A),
      );
    }
    final rope = side < 0 ? lime : const Color(0xFFFF7A5C);
    final twist = side < 0 ? const Color(0xFF8FB52A) : const Color(0xFFC9472F);
    for (var i = 0; i < 70; i++) {
      c.canvas.drawLine(
        points[i],
        points[i + 1],
        Paint()
          ..strokeWidth = widths[i]
          ..strokeCap = StrokeCap.round
          ..color = rope,
      );
    }
    for (var i = 4; i < 69; i += 2) {
      final along = points[i + 1] - points[i];
      final n = Offset(-along.dy, along.dx) / math.max(0.1, along.distance);
      final w = widths[i] * 0.42;
      final lean = along / math.max(0.1, along.distance) * w * 0.7;
      c.canvas.drawLine(
        points[i] - n * w - lean,
        points[i] + n * w + lean,
        Paint()
          ..strokeWidth = math.max(1, widths[i] * 0.13)
          ..color = twist,
      );
    }
  }
  // Chalk shaken loose.
  for (var i = 0; i < 26; i++) {
    final q = (t / 6 * 6 + noise(i)) % 1;
    c.circle(
      180 + (noise(i + 40) - 0.5) * 340,
      560 - q * (60 + 160 * noise(i + 70)),
      1.5 + 2.5 * noise(i + 100),
      Color.fromRGBO(240, 232, 255, 0.7 * (1 - q) * power),
    );
  }
}

// Neon Gym

/// [path] as a lit tube: a wide faint glow, the colour, a pale core.
void _neon(
  SceneCanvas c,
  Path path,
  Color color,
  double on, {
  double width = 6,
}) {
  if (on < 1) {
    c.stroke(path, const Color(0xFF3A3350), width);
  }
  if (on <= 0) return;
  c
    ..stroke(path, color.withValues(alpha: 0.1 * on), width * 5.4)
    ..stroke(path, color.withValues(alpha: 0.18 * on), width * 3)
    ..stroke(path, color.withValues(alpha: on), width)
    ..stroke(
      path,
      Color.lerp(color, Colors.white, 0.75)!.withValues(alpha: on),
      width * 0.36,
    );
}

/// The courses of the brick wall, drawn once.
final Path _bricks = () {
  final path = Path();
  for (var row = 0; row < 25; row++) {
    for (var i = -1; i < 8; i++) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * 52 + (row.isEven ? 0 : 26), row * 21, 49, 18),
          const Radius.circular(2),
        ),
      );
    }
  }
  return path;
}();

final Path _dumbbell = parsePath(
  'M-40 0H40 M-40 -24H-56V24H-40Z M40 -24H56V24H40Z '
  'M-56 -15H-68V15H-56 M56 -15H68V15H56',
);

void paintNeonGym(SceneCanvas c, double t, SceneStats s) {
  const pink = Color(0xFFFF3D8B);
  const cyan = Color(0xFF2CE6F5);
  const amber = Color(0xFFFFC247);
  // Each tube blinks once, then holds: no fast flashing.
  double lit(double from) {
    if (t < from) return 0;
    if (t > from + 0.45) return 1;
    return (t - from - 0.2).abs() < 0.07 ? 0.3 : 0.9;
  }

  final frame = lit(0.1);
  final sign = lit(0.45);
  final figures = lit(0.8);
  final wall = 0.25 + 0.75 * easeInOut(span(t, 0.1, 1.3));
  c
    ..rect(0, 0, 360, 640, const Color(0xFF15102A))
    ..shape(
      _bricks,
      Color.lerp(const Color(0xFF1C1636), const Color(0xFF33235A), wall)!,
    );
  // The light the tubes throw on the bricks.
  void pool(Offset at, double r, Color color, double on) => c.canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.34 * on),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: r)),
      );
  pool(const Offset(180, 224), 250, pink, span(t, 0.8, 1.3));
  pool(const Offset(180, 424), 170, cyan, span(t, 0.45, 0.95));

  // The frame round the time.
  final box = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 74, 320, 246),
        const Radius.circular(26),
      ),
    );
  _neon(c, box, cyan, frame, width: 5);

  // The time itself: glow behind, pale in front.
  final time = timeAt(s.time, easeOut(span(t, 0.9, 3.4)));
  caption(
    c,
    116,
    s.l10n.sceneWorkoutTime,
    color: Color.lerp(const Color(0xFF4A3F66), amber, figures)!,
    maxWidth: 280,
  );
  if (figures > 0) {
    for (final (d, alpha) in const [(7.0, 0.1), (4.0, 0.2), (2.0, 0.45)]) {
      for (var k = 0; k < 8; k++) {
        figure(
          c,
          236 + math.sin(k * tau / 8) * d,
          132,
          time,
          x: 177 + math.cos(k * tau / 8) * d,
          color: pink.withValues(alpha: alpha * figures * 0.55),
          maxWidth: 284,
        );
      }
    }
  }
  figure(
    c,
    236,
    132,
    time,
    x: 177,
    color:
        Color.lerp(const Color(0xFF3A3350), const Color(0xFFFFE6F0), figures)!,
    maxWidth: 284,
  );
  c.faded(
    span(t, 3.3, 3.8),
    () => statRow(
      c,
      286,
      [
        if (s.calories > 0)
          (value: s.caloriesAt(easeOut(span(t, 3.3, 4.4))), label: 'KCAL'),
        ...s.row([Metric.heartRate]),
      ],
      size: 42,
      label: 12,
      spread: 136,
      color: amber,
    ),
  );

  // The sign: a dumbbell lifted and lowered, tube by tube, as signs do.
  const places = [
    (Offset(180, 476), 0.0),
    (Offset(180, 432), -9.0),
    (Offset(180, 388), 0.0),
  ];
  final beat = (t * 4).floor() % 4;
  final now = const [0, 1, 2, 1][beat];
  for (final (i, (at, turn)) in places.indexed) {
    c.group(x: at.dx, y: at.dy, turn: turn, () {
      final on = i == now ? sign : 0.0;
      if (on == 0) {
        c.stroke(_dumbbell, const Color(0xFF2E2648), 3);
      } else {
        _neon(c, _dumbbell, cyan, on);
      }
    });
  }
  // Marks on both sides that climb with it.
  for (var i = 0; i < 3; i++) {
    for (final side in const [-1.0, 1.0]) {
      c.group(x: 180 + side * 112, y: 476 - i * 44, () {
        final chevron = parsePath('M-14 8L0 -7L14 8');
        _neon(c, chevron, pink, i <= now ? sign : 0, width: 5);
      });
    }
  }

  // The floor, the rack's shadow on it, and the lights in its shine.
  c
    ..rect(0, 524, 360, 116, const Color(0xFF0D0A1C))
    ..rect(0, 520, 360, 5, const Color(0xFF41306B));
  for (var i = 0; i < 16; i++) {
    final y = 532 + i * 6.6;
    final sway = math.sin(t / 6 * tau * 2 + i * 0.9) * 5;
    final w = 150 - i * 5.0 + 22 * noise(i);
    c
      ..rect(
        180 - w / 2 + sway,
        y,
        w,
        2.6,
        cyan.withValues(alpha: 0.4 * sign * (1 - i / 18)),
        r: 1.3,
      )
      ..rect(
        180 - w * 0.95 + sway,
        y + 3,
        w * 0.3,
        2.2,
        pink.withValues(alpha: 0.4 * figures * (1 - i / 18)),
        r: 1.1,
      )
      ..rect(
        180 + w * 0.65 + sway,
        y + 3,
        w * 0.3,
        2.2,
        pink.withValues(alpha: 0.4 * figures * (1 - i / 18)),
        r: 1.1,
      );
  }
  // Real weights standing in the dark, edged by the light.
  for (final (x, k, mirrored) in const [
    (44.0, 1.0, false),
    (318.0, 1.0, true),
  ]) {
    c.group(x: x, y: 566, scaleX: mirrored ? -k : k, scaleY: k, () {
      for (final (dx, r, rim) in const [
        (-14.0, 46.0, pink),
        (4.0, 38.0, cyan),
        (20.0, 29.0, amber),
      ]) {
        c
          ..ellipse(dx, -r, r * 0.42, r, const Color(0xFF0A0716))
          ..ellipse(dx + 3, -r, r * 0.4, r * 0.96, const Color(0xFF231A40))
          ..ellipse(dx + 3, -r, r * 0.12, r * 0.28, const Color(0xFF0A0716))
          ..stroke(
            Path()
              ..addArc(
                Rect.fromCenter(
                  center: Offset(dx + 3, -r),
                  width: r * 0.8,
                  height: r * 1.92,
                ),
                -math.pi * 0.46,
                math.pi * 0.7,
              ),
            rim.withValues(alpha: 0.25 + 0.65 * sign),
            2.4,
          );
      }
    });
  }
}
