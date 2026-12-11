import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

// Animals (Dec 2026).

const List<Metric> _row = [Metric.time, Metric.rate, Metric.heartRate];

Path _oval(double x, double y, double rx, double ry) => Path()
  ..addOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
  );

/// A dog seen from its right side, standing on (0, 0), about 190 tall.
/// [step] turns the legs, [wag] the tail (degrees), [bounce] the ear.
void dog(
  SceneCanvas c, {
  double step = 0,
  double wag = 0,
  double bounce = 0,
  bool ball = false,
}) {
  const fur = Color(0xFFE9A046);
  const dark = Color(0xFFB96A22);
  const cream = Color(0xFFFFEFD6);
  const ink = Color(0xFF2B1B12);
  void leg(double x, double turn, Color color, Color paw) => c.group(
        () => c
          ..rect(-9, -8, 18, 78, color, r: 9)
          ..rect(-9, 54, 25, 16, paw, r: 8),
        x: x,
        y: -70,
        turn: turn,
      );
  final swing = math.sin(step) * 24;
  // The far pair, darker.
  leg(-38, swing, dark, dark);
  leg(50, -swing, dark, dark);
  c
    ..group(
      () => c
        ..line('M0 0Q-30 -6 -34 -46', fur, 15)
        ..line('M-31 -28Q-34 -36 -34 -46', cream, 13),
      x: -66,
      y: -100,
      turn: wag,
    )
    ..rect(-80, -122, 152, 66, fur, r: 32)
    ..path('M-40 -60Q0 -48 48 -64L40 -78Q0 -66 -40 -74Z', cream)
    // Neck and chest.
    ..path('M22 -112L58 -166L102 -140L74 -62Q50 -54 34 -70Z', fur)
    ..path('M72 -128L94 -134L75 -66Q60 -60 54 -72Z', cream);
  leg(-56, -swing, fur, cream);
  leg(34, swing, fur, cream);
  c
    ..line('M50 -134L88 -114', const Color(0xFFD93A3A), 10)
    ..circle(80, -104, 7, const Color(0xFFF7C948))
    // Head.
    ..circle(86, -160, 34, fur)
    ..rect(92, -166, 58, 34, cream, r: 16)
    ..path('M78 -192Q100 -196 112 -178Q98 -166 88 -168Z', cream)
    ..ellipse(147, -162, 9, 7, ink)
    ..circle(101, -170, 5, ink)
    ..circle(102.6, -171.6, 1.6, Colors.white);
  if (ball) {
    c
      ..circle(150, -138, 14, const Color(0xFFD4EE3B))
      ..line('M139 -146Q150 -138 144 -126', Colors.white, 2.4);
  } else {
    c
      ..path(
        'M112 -134Q126 -126 140 -136L136 -112Q126 -102 118 -114Z',
        const Color(0xFFF0707A),
      )
      ..line('M106 -139Q126 -130 144 -140', ink, 3);
  }
  c.group(
    () => c.path('M4 -6Q-34 4 -27 52Q-8 66 8 32Q14 6 4 -6Z', dark),
    x: 76,
    y: -182,
    turn: bounce,
  );
}

void _parkTree(SceneCanvas c, double x, double y, double s, Color leaf) =>
    c.group(
      () => c
        ..rect(-6, -60, 12, 62, const Color(0xFF8A5A3B), r: 4)
        ..circle(0, -98, 44, leaf)
        ..circle(-30, -78, 28, leaf)
        ..circle(32, -76, 30, leaf)
        ..circle(-10, -112, 22, Colors.white.withValues(alpha: 0.12)),
      x: x,
      y: y,
      scaleX: s,
    );

// Fetch: a dog trots through the park after a ball and catches it.
void paintFetch(SceneCanvas c, double t, SceneStats s) {
  double wrap(double x, double speed, double width) =>
      (x - t * speed) % width - 80;
  c
    ..rect(0, 0, 360, 640, const Color(0xFF1FA3A3))
    ..circle(318, 30, 120, const Color(0xFF2CB3AE))
    ..circle(318, 30, 78, const Color(0xFF45C3B8))
    ..circle(318, 30, 42, const Color(0xFFFFE08A))
    ..path(
      'M0 400Q70 340 150 384T300 372T360 380V640H0Z',
      const Color(0xFF178686),
    );
  for (var i = 0; i < 4; i++) {
    _parkTree(c, wrap(i * 130.0, 34, 520), 446, 0.8, const Color(0xFF12706C));
  }
  c.rect(0, 436, 360, 204, const Color(0xFF8CCB5E));
  for (var i = 0; i < 3; i++) {
    _parkTree(
      c,
      wrap(40 + i * 190.0, 78, 570),
      470,
      1.15,
      const Color(0xFF3F9A55),
    );
  }
  c
    ..path('M0 500Q180 478 360 500V640H0Z', const Color(0xFFF3D9A4))
    ..path('M0 600Q180 584 360 600V640H0Z', const Color(0xFF6DB34B));
  // Tufts and stones on the path, so the ground moves.
  for (var i = 0; i < 9; i++) {
    final x = (noise(i) * 460 - t * 150) % 460 - 50;
    c
      ..ellipse(x, 512 + noise(i + 40) * 66, 9, 3, const Color(0xFFDDBB7C))
      ..path('M${x + 60} 622l5 -16l4 16l7 -12l1 12Z', const Color(0xFF4F9339));
  }
  caption(c, 96, s.l10n.sceneWalked(s.unit));
  figure(c, 214, 138, s.distanceAt(easeOut(span(t, 0.2, 3))));
  c.faded(span(t, 2.9, 3.4), () => statRow(c, 258, s.row(_row), size: 34));

  const caught = 3.85;
  final jump = math.sin(span(t, 3.4, 4.3) * math.pi);
  final held = t >= caught;
  final beat = t * (held ? 9 : 11);
  // Shadow, dog, ball.
  c
    ..ellipse(150, 574, 92 - jump * 22, 9, const Color(0x33553311))
    ..group(
      () => dog(
        c,
        step: t * 10.5,
        wag: math.sin(beat * 1.6) * 20,
        bounce: math.sin(t * 21) * 7 - jump * 26,
        ball: held,
      ),
      x: 128,
      y: 572 - jump * 78 - math.sin(t * 21).abs() * 5,
      turn: -jump * 9,
    );
  if (!held) {
    final to = span(t, 3.1, caught);
    final hop = math.sin(t * 4.6).abs();
    final x = lerp(322, 282, to);
    final y = lerp(556 - hop * 96, 352, easeInOut(to));
    c
      ..ellipse(x, 572, 13, 3.5, const Color(0x33553311))
      ..group(
        () => c
          ..circle(0, 0, 15, const Color(0xFFD4EE3B))
          ..line('M-12 -8Q0 0 -7 13', Colors.white, 2.6)
          ..line('M12 8Q0 0 7 -13', Colors.white, 2.6),
        x: x,
        y: y,
        turn: t * 260,
      );
  }
}

/// A black cat sitting, seen from the front, its base on (0, 0), 190 tall.
/// [look] moves the pupils (-1 to 1 each way).
void cat(
  SceneCanvas c, {
  Offset look = Offset.zero,
  double blink = 0,
  double tail = 0,
  double headTurn = 0,
  Offset? paw,
}) {
  const fur = Color(0xFF2A2044);
  const light = Color(0xFF43346A);
  const pink = Color(0xFFFF9FA8);
  c
    ..path(
      'M-52 0Q-64 -62 -30 -112Q0 -130 30 -112Q64 -62 52 0Q0 10 -52 0Z',
      fur,
    )
    ..path('M-16 -84Q0 -68 16 -84Q22 -52 0 -40Q-22 -52 -16 -84Z', light)
    ..ellipse(-22, -3, 18, 11, light)
    ..ellipse(22, -3, 18, 11, light);
  if (paw != null) {
    c
      ..stroke(
        Path()
          ..moveTo(34, -62)
          ..quadraticBezierTo(paw.dx * 0.6, paw.dy - 22, paw.dx, paw.dy),
        fur,
        22,
      )
      ..circle(paw.dx, paw.dy, 13, light);
  }
  c.group(
    () {
      c
        ..path('M-48 -8L-46 -62L-10 -32Z M48 -8L46 -62L10 -32Z', fur)
        ..path('M-41 -20L-40 -49L-20 -31Z M41 -20L40 -49L20 -31Z', pink)
        ..ellipse(0, 0, 51, 41, fur)
        ..path('M-20 15Q0 8 20 15Q16 34 0 34Q-16 34 -20 15Z', light)
        ..path('M-6 10H6L0 17Z', pink)
        ..line('M0 17V22M0 22Q-6 28 -12 23M0 22Q6 28 12 23', pink, 2)
        ..line(
          'M-30 14L-66 8M-30 20L-66 24M30 14L66 8M30 20L66 24',
          const Color(0x88FFFFFF),
          1.6,
        );
      final open = 1 - blink;
      for (final x in const [-21.0, 21.0]) {
        c.group(
          () => c
            ..ellipse(0, 0, 13, 14, const Color(0xFFFFD84D))
            ..ellipse(look.dx * 5, look.dy * 4, 5.5, 11, fur)
            ..circle(look.dx * 5 + 2, look.dy * 4 - 4, 2, Colors.white),
          x: x,
          y: -6,
          scaleX: 1,
          scaleY: math.max(0.08, open),
        );
      }
    },
    y: -132,
    turn: headTurn,
  );
  final tip = tail * 26;
  c.stroke(
    Path()
      ..moveTo(-40, -8)
      ..quadraticBezierTo(-104, 0, -106 + tip * 0.3, 46)
      ..quadraticBezierTo(-108 + tip * 0.6, 78, -126 + tip, 92),
    fur,
    15,
  );
}

// On Top: a cat sits on the number and pushes a mug off it.
void paintOnTop(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFFF0655C))
    ..circle(180, 250, 190, const Color(0xFFF57A6B))
    ..circle(180, 250, 132, const Color(0xFFFA9080))
    ..rect(0, 504, 360, 136, const Color(0xFF8F2F4A))
    ..rect(0, 504, 360, 8, const Color(0xFFB3425A))
    // A plant and a pile of books on the floor.
    ..path('M34 494L40 532H82L88 494Z', const Color(0xFFFFD27A));
  for (final (x, y, a) in const [
    (46.0, 444.0, -28.0),
    (62.0, 426.0, 0.0),
    (78.0, 446.0, 28.0),
  ]) {
    c.group(
      () => c.path('M0 60Q-18 20 0 -22Q18 20 0 60Z', const Color(0xFF2E8B74)),
      x: x,
      y: y,
      turn: a + math.sin(t / 6 * tau * 2) * 2,
    );
  }
  c
    ..rect(250, 518, 92, 16, const Color(0xFF3FA7D6), r: 3)
    ..rect(258, 502, 78, 16, const Color(0xFFFFD27A), r: 3)
    ..rect(246, 534, 98, 16, const Color(0xFF2A2044), r: 3);

  const top = 372.0;
  const push = 3.0;
  const off = 3.7;
  final reach = t < off + 0.25
      ? easeInOut(span(t, push - 0.5, off))
      : 1 - easeInOut(span(t, off + 0.25, off + 0.8));
  // The mug slides, tips over the edge, falls and is gone.
  final fall = math.max<double>(0, t - off);
  final mugX = 268 + easeInOut(span(t, push, off)) * 46 + fall * 46;
  final mugY = top + 620 * fall * fall;
  c.group(
    () => c
      ..stroke(_oval(19, -18, 10, 10), const Color(0xFF3FA7D6), 6)
      ..rect(-17, -38, 34, 38, const Color(0xFF3FA7D6), r: 5)
      ..rect(-17, -30, 34, 7, Colors.white),
    x: mugX,
    y: mugY,
    turn: fall * 260,
  );
  // With a theme instead of the number, the cat still needs a seat.
  if (!c.figures) {
    c
      ..rect(112, top + 18, 10, 26, const Color(0xFF8F2F4A), r: 3)
      ..rect(262, top + 18, 10, 26, const Color(0xFF8F2F4A), r: 3)
      ..rect(84, top, 216, 20, const Color(0xFFFFD27A), r: 5)
      ..rect(84, top + 13, 216, 7, const Color(0xFFE0A94E), r: 3);
  }
  figure(
    c,
    top + 100,
    142,
    s.distanceAt(easeOut(span(t, 0.1, 2.4))),
    x: 178,
  );
  final look = t < push - 0.6
      ? Offset(math.sin(t * 2.2) * 0.9, 0.3)
      : t < off + 0.1
          ? const Offset(0.9, 0.5)
          : t < off + 0.9
              ? const Offset(0.9, 1)
              : Offset.zero;
  final blinks = [
    for (final at in const [1.1, 2.0, 5.0, 5.3])
      1 - ((t - at).abs() / 0.11).clamp(0.0, 1.0),
  ].fold<double>(0, math.max);
  c.group(
    () => cat(
      c,
      look: look,
      blink: blinks,
      tail: math.sin(t / 6 * tau * 3),
      headTurn: math.sin(t / 6 * tau * 2) * 4 + (t > push - 0.5 ? 4 : 0),
      paw: reach > 0.02 ? Offset(40 + reach * 62, -48 + reach * 22) : null,
    ),
    x: 168,
    y: top + 3,
  );
  caption(c, 122, s.l10n.sceneDistance(s.unit));
  c.faded(span(t, 4.3, 4.8), () => statRow(c, 590, s.row(_row), size: 36));
}

/// A lion's face around (0, 0); the mane reaches about 150 out. [roar]
/// opens the mouth (0 to 1).
void lion(SceneCanvas c, {double t = 0, double roar = 0, double blink = 0}) {
  const mane = [Color(0xFF6E2418), Color(0xFF96351D), Color(0xFFBF4F22)];
  const fur = Color(0xFFF5B14C);
  const cream = Color(0xFFFFE9C2);
  const ink = Color(0xFF3A1710);
  final puff = 1 + roar * 0.12;
  for (final (ring, (n, out, rx, ry)) in const [
    (18, 112.0, 25.0, 46.0),
    (16, 92.0, 23.0, 42.0),
    (14, 72.0, 22.0, 36.0),
  ].indexed) {
    for (var i = 0; i < n; i++) {
      final sway = math.sin(t / 6 * tau * 2 + i * 1.3 + ring) * 4;
      c.group(
        () => c.ellipse(0, -out, rx, ry, mane[ring]),
        turn: i * 360 / n + ring * 9 + sway,
        scaleX: puff,
      );
    }
  }
  final jaw = roar * 34;
  c
    ..circle(-62, -62, 24, fur)
    ..circle(62, -62, 24, fur)
    ..circle(-62, -62, 13, mane[1])
    ..circle(62, -62, 13, mane[1])
    ..path(
      'M-74 -20Q-74 -84 0 -84Q74 -84 74 -20Q72 46 34 66H-34Q-72 46 -74 -20Z',
      fur,
    )
    ..path('M-26 -80L-12 -46H12L26 -80L8 -70L0 -82L-8 -70Z', mane[2])
    // Beard and mouth.
    ..ellipse(0, 70 + jaw, 34, 22, mane[1])
    ..ellipse(0, 54 + jaw * 0.6, 32, 14 + jaw * 0.75, const Color(0xFF7A1420));
  if (roar > 0.05) {
    c
      ..ellipse(0, 62 + jaw, 19, 5 + jaw * 0.28, const Color(0xFFF0707A))
      ..group(
        () => c.path(
          'M-22 40L-14 62L-7 40Z M22 40L14 62L7 40Z',
          Colors.white,
        ),
        y: 8 * roar,
        scaleX: 1,
        scaleY: 0.6 + roar * 0.4,
      );
  }
  c
    ..ellipse(-20, 34, 27, 21, cream)
    ..ellipse(20, 34, 27, 21, cream)
    ..path('M-17 6H17Q14 24 0 27Q-14 24 -17 6Z', ink)
    ..path('M-13 -50H13L17 8H-17Z', const Color(0xFFFFC66B));
  for (final (x, y) in const [(-30, 32), (-20, 40), (30, 32), (20, 40)]) {
    c.circle(x.toDouble(), y.toDouble(), 2, mane[2]);
  }
  for (final side in const [-1.0, 1.0]) {
    c.group(
      () => c
        ..ellipse(0, 0, 10, 11, ink)
        ..circle(3, -4, 3, Colors.white),
      x: side * 37,
      y: -22,
      scaleX: 1,
      scaleY: math.max(0.1, 1 - math.max(blink, roar * 0.75)),
    );
    c.group(
      () => c.rect(-15, -4, 30, 8, mane[1], r: 4),
      x: side * 38,
      y: -42,
      turn: side * (8 + roar * 16),
    );
  }
}

void savannah(SceneCanvas c, double t) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFFD9423D))
    ..rect(0, 150, 360, 490, const Color(0xFFE65A3C))
    ..rect(0, 270, 360, 370, const Color(0xFFF1783A))
    ..rect(0, 370, 360, 270, const Color(0xFFF99A3D))
    ..circle(180, 430, 176, const Color(0xFFFBB54A))
    ..circle(180, 430, 140, const Color(0xFFFFD06A));
  // Acacias.
  for (final (x, y, k) in const [(38.0, 478.0, 1.0), (330.0, 470.0, 0.8)]) {
    c.group(
      () => c
        ..line(
          'M0 0Q-4 -40 4 -74M1 -44Q-16 -62 -28 -72M2 -52Q18 -66 32 -74',
          const Color(0xFF8A2F25),
          6,
        )
        ..path(
          'M-58 -72Q-40 -98 4 -94Q50 -98 62 -74Q0 -82 -58 -72Z',
          const Color(0xFF8A2F25),
        ),
      x: x,
      y: y,
      scaleX: k,
    );
  }
  c.rect(0, 474, 360, 166, const Color(0xFFB9472B));
}

void grass(SceneCanvas c, double t, {double height = 70, int seed = 0}) {
  for (var i = 0; i < 46; i++) {
    final h = height * (0.6 + noise(i + seed) * 0.7);
    final lean =
        math.sin(t / 6 * tau * 2 + i * 0.5) * 7 + noise(i + 9) * 14 - 7;
    final x = i * 8.2 - 8;
    c.shape(
      Path()
        ..moveTo(x - 5, 644)
        ..quadraticBezierTo(x, 640 - h * 0.6, x + lean, 640 - h)
        ..quadraticBezierTo(x + 5, 640 - h * 0.5, x + 6, 644)
        ..close(),
      i.isEven ? const Color(0xFF6E2418) : const Color(0xFF8A3320),
    );
  }
}

// King: the lion roars and the number shakes.
void paintKing(SceneCanvas c, double t, SceneStats s) {
  savannah(c, t);
  final roar = easeOut(span(t, 2.3, 2.7)) * (1 - easeInOut(span(t, 3.9, 4.5)));
  for (var i = 0; i < 3; i++) {
    final p = ((t - 2.5) * 0.9 + i / 3) % 1;
    c.faded(roar * (1 - p) * 0.5, () {
      c.stroke(
        _oval(180, 440, 150 + p * 170, 150 + p * 170),
        const Color(0xFFFFF0CC),
        7,
      );
    });
  }
  final shake = roar * 5;
  c
    ..group(
      () {
        caption(c, 96, s.l10n.sceneDistance(s.unit));
        figure(c, 214, 142, s.distanceAt(easeOut(span(t, 0.2, 2.4))));
      },
      x: math.sin(t * 71) * shake,
      y: math.cos(t * 59) * shake,
    )
    ..faded(
      span(t, 2.6, 3.1),
      () => statRow(c, 258, s.row(_row), size: 34),
    );
  final blink = [
    for (final at in const [1.2, 5.1])
      1 - ((t - at).abs() / 0.12).clamp(0.0, 1.0),
  ].fold<double>(0, math.max);
  c.group(
    () => lion(c, t: t, roar: roar, blink: blink),
    x: 180 + math.sin(t * 60) * roar * 1.5,
    y: 462 - roar * 8,
    turn: math.sin(t / 6 * tau) * 2.5,
  );
  grass(c, t);
}
