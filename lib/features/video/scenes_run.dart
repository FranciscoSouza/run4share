import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

const List<Metric> _runStats = [Metric.time, Metric.rate, Metric.heartRate];

// Race Morning

const List<Color> _confetti = [
  Color(0xFFFFD166),
  Color(0xFFF25C78),
  Color(0xFF3FC1C9),
  Colors.white,
  Color(0xFF8BD450),
];

void paintRaceMorning(SceneCanvas c, double t, SceneStats s) {
  const horizon = 400.0;
  double near(double z) => math.pow(z, 2.4).toDouble();
  // Barriers passed: quick, then slowing to the line.
  final run = easeOut(span(t, 0, 3.6)) * 26 + t * 0.12;
  final arch = lerp(0.05, 1, math.pow(span(t, 0.2, 3.3), 2.2).toDouble());

  c
    ..rect(0, 0, 360, 640, const Color(0xFF5B5FC7))
    ..rect(0, 120, 360, 280, const Color(0xFF8A6FD0))
    ..rect(0, 220, 360, 180, const Color(0xFFC77BC0))
    ..rect(0, 300, 360, 100, const Color(0xFFF49A8C))
    ..circle(180, 392, 92, const Color(0xFFFBB98A))
    ..circle(180, 392, 58, const Color(0xFFFFE3A6))
    // The town behind the course.
    ..path(
      'M0 400V352H26V334H58V362H78V318H92L100 296L108 318H122V356H148V372H212 '
      'V346H236V360H254V322H288V350H306V338H334V356H360V400Z',
      const Color(0xFF7C4C8F),
    )
    ..rect(0, horizon, 360, 240, const Color(0xFF4C8C6A))
    ..path('M172 400H188L470 640H-110Z', const Color(0xFF3B3A55))
    ..path(
      'M179 400H181L192 640H168Z',
      const Color(0x55FFFFFF),
    );

  // Barriers with coloured boards on both sides.
  const steps = 9;
  for (var j = run.floor() - steps + 1; j <= run.floor(); j++) {
    final z = (run - j) / steps;
    final z2 = math.min<double>(1.15, z + 0.085);
    final board = _confetti[j % 3 == 0 ? 0 : (j % 3 == 1 ? 2 : 1)];
    for (final side in const [-1, 1]) {
      double x(double z) => 180 + side * (9 + 250 * near(z));
      double y(double z) => horizon + 200 * near(z);
      double h(double z) => 3 + 92 * near(z);
      c
        ..shape(
          Path()
            ..addPolygon(
              [
                Offset(x(z), y(z)),
                Offset(x(z2), y(z2)),
                Offset(x(z2), y(z2) - h(z2)),
                Offset(x(z), y(z) - h(z)),
              ],
              true,
            ),
          board,
        )
        ..shape(
          Path()
            ..addPolygon(
              [
                Offset(x(z), y(z) - h(z) * 0.82),
                Offset(x(z2), y(z2) - h(z2) * 0.82),
                Offset(x(z2), y(z2) - h(z2)),
                Offset(x(z), y(z) - h(z)),
              ],
              true,
            ),
          Colors.white,
        );
    }
  }

  // The finish arch, coming closer until it frames the scene.
  c.group(x: 180, y: horizon, scaleX: arch, () {
    // Chequered line on the road.
    for (var row = 0; row < 2; row++) {
      for (var i = 0; i < 16; i++) {
        c.rect(
          -176 + i * 22,
          146 + row * 13,
          22,
          13,
          (i + row).isEven ? Colors.white : const Color(0xFF1B1A2B),
        );
      }
    }
    const blue = Color(0xFF0077BD);
    const dark = Color(0xFF005F97);
    c
      ..path('M-176 160V-376H-132V160Z M132 160V-376H176V160Z', blue)
      ..path('M-144 160V-280H-132V160Z M132 160V-280H144V160Z', dark)
      ..rect(-180, -388, 360, 112, blue, r: 16)
      ..rect(-180, -292, 360, 16, dark, r: 8)
      ..rect(-92, -376, 184, 76, const Color(0xFF14121F), r: 8);
    for (var i = 0; i < 8; i++) {
      for (final x in const [-170.0, 106.0]) {
        c.rect(
          x + (i % 4) * 16,
          -352 + (i ~/ 4) * 16,
          16,
          16,
          (i + i ~/ 4).isEven ? Colors.white : const Color(0xFF14121F),
        );
      }
    }
    c.text(
      0,
      -319,
      54,
      timeAt(s.time, easeOut(span(t, 0.2, 3.3))),
      color: const Color(0xFFFFD166),
      weight: FontWeight.w800,
      maxWidth: 166,
    );
  });

  caption(c, 176, s.l10n.sceneDistance(s.unit));
  figure(
    c,
    304,
    150,
    s.distanceAt(easeOut(span(t, 0.2, 3.3))),
    maxWidth: 256,
  );
  c.faded(
    span(t, 3.3, 3.8),
    () => statRow(
      c,
      350,
      s.row([Metric.rate, Metric.heartRate]),
      size: 34,
      spread: 116,
    ),
  );

  // Confetti from both pillars.
  if (t > 3.2) {
    for (var i = 0; i < 70; i++) {
      final age = t - 3.2 - noise(i) * 0.5;
      if (age <= 0) continue;
      final side = i.isEven ? 1 : -1;
      final x = 180 -
          side * 170 +
          side * (40 + 290 * noise(i + 100)) * easeOut(span(age, 0, 1.6)) +
          math.sin(age * 4 + i) * 7;
      final y = 420 -
          (180 + 300 * noise(i + 200)) * easeOut(span(age, 0, 0.9)) +
          70 * age * age;
      c.group(
        () => c.rect(-4, -2.5, 8, 5, _confetti[i % 5]),
        x: x,
        y: y,
        turn: age * 300 + i * 50,
        scaleX: 1,
        scaleY: math.cos(age * 7 + i).abs() + 0.15,
      );
    }
  }
}

// Rio Sunrise

void _palm(SceneCanvas c, double x, double sway) => c.group(x: x, y: 560, () {
      const dark = Color(0xFF3A1D46);
      c
        ..path('M-9 0Q4 -190 30 -330L40 -328Q22 -180 11 0Z', dark)
        ..group(x: 35, y: -330, turn: sway, () {
          for (final (turn, k) in const [
            (-12.0, 1.0),
            (22.0, 1.05),
            (62.0, 0.8),
            (168.0, 1.05),
            (200.0, 1.0),
            (128.0, 0.85),
            (-58.0, 0.75),
            (-112.0, 0.72),
          ]) {
            c.group(
              () => c.path(
                'M0 0Q46 -36 108 10Q92 4 86 12Q76 0 66 8Q54 -6 46 4 '
                'Q30 -8 0 0Z',
                dark,
              ),
              turn: turn,
              scaleX: k,
              scaleY: turn > 90 || turn < -90 ? -k : k,
            );
          }
          c
            ..circle(-5, 8, 7, const Color(0xFF5A2E50))
            ..circle(8, 9, 7, const Color(0xFF5A2E50));
        });
    });

/// The promenade's black-and-white waves, one tile 120 wide.
final Path _calcadao = () {
  final path = Path();
  for (var band = 0; band < 3; band++) {
    final y = 560.0 + band * 34;
    const step = 4.0;
    double wave(double x) => math.sin(x / 120 * tau) * 12;
    path.moveTo(-120, y + wave(-120));
    for (var x = -120.0; x <= 480; x += step) {
      path.lineTo(x, y + wave(x));
    }
    for (var x = 480.0; x >= -120; x -= step) {
      path.lineTo(x, y + 17 + wave(x));
    }
    path.close();
  }
  return path;
}();

void paintRio(SceneCanvas c, double t, SceneStats s) {
  final rise = easeOut(span(t, 0, 4));
  final sun = 420 - 84 * rise;
  c
    ..rect(0, 0, 360, 640, const Color(0xFFE8486B))
    ..rect(0, 110, 360, 350, const Color(0xFFF26A5E))
    ..rect(0, 210, 360, 250, const Color(0xFFF98F56))
    ..rect(0, 310, 360, 150, const Color(0xFFFFB75E))
    ..circle(112, sun, 78, const Color(0xFFFFCB73))
    ..circle(112, sun, 50, const Color(0xFFFFF0B8))
    // Hills across the bay.
    ..path(
      'M-10 440Q30 392 66 410Q100 372 140 404Q180 386 214 410Q250 380 300 402 '
      'Q340 376 380 410V440Z',
      const Color(0xFFD4627A),
    )
    // Sugarloaf, with its shaded side, and the lower hill.
    ..path(
      'M196 446Q200 356 226 306Q246 268 272 282 '
      'Q312 306 326 372Q334 410 350 446Z',
      const Color(0xFF7A3163),
    )
    ..path(
      'M262 279Q312 296 326 372Q334 410 350 446H288Q292 340 262 279Z',
      const Color(0xFF5C2454),
    )
    ..path(
      'M36 446Q52 396 96 382Q140 380 160 408Q178 426 200 446Z',
      const Color(0xFF8E3A6A),
    )
    ..path(
      'M128 386Q148 392 160 408Q178 426 200 446H142Q146 408 128 386Z',
      const Color(0xFF6E2C5D),
    );
  // The cable car, up the wire.
  final ride = easeInOut(span(t, 0.2, 5.8));
  const from = Offset(112, 380);
  const to = Offset(252, 281);
  final at =
      Offset.lerp(from, to, ride)! + Offset(0, math.sin(ride * math.pi) * 12);
  c
    ..line('M112 380Q182 354 252 281', const Color(0xFF45193F), 1.4)
    ..group(
      x: at.dx,
      y: at.dy,
      turn: math.sin(t * 2.4) * 3,
      () => c
        ..line('M0 0V8', const Color(0xFF45193F), 1.6)
        ..rect(-12, 8, 24, 14, const Color(0xFFFFF4E0), r: 5)
        ..rect(-9, 11, 18, 5, const Color(0xFF45193F), r: 2),
    )
    ..rect(246, 274, 14, 8, const Color(0xFF45193F), r: 2)
    // The bay.
    ..rect(0, 440, 360, 80, const Color(0xFF2E8C9E))
    ..rect(0, 440, 360, 22, const Color(0xFF56AEB0));
  for (var i = 0; i < 16; i++) {
    final w = 10 + 26 * noise(i) * (0.5 + 0.5 * math.sin(t * 2.1 + i * 2));
    c.rect(
      112 - w / 2 + (noise(i + 40) - 0.5) * (30 + i * 5),
      444 + i * 4.4,
      w,
      2.4,
      const Color(0xFFFFD98E),
      r: 1.2,
    );
  }
  final surf = Path()..moveTo(0, 530);
  for (var x = 0.0; x <= 360; x += 8) {
    surf.lineTo(
      x,
      504 + math.sin(x / 40 + t / 6 * tau) * 4 + math.sin(t / 6 * tau * 2) * 4,
    );
  }
  surf
    ..lineTo(360, 530)
    ..close();
  c
    ..shape(surf.shift(const Offset(0, -5)), Colors.white)
    ..shape(surf, const Color(0xFFF3D9A4))
    ..rect(0, 524, 360, 30, const Color(0xFFF3D9A4));
  // Parasols on the sand.
  for (var i = 0; i < 4; i++) {
    final x = (i * 130 - t * 520 / 6 * 1) % 520 - 70;
    final color = const [
      Color(0xFF1FA06A),
      Color(0xFFFFD23F),
      Color(0xFF2B6CC4),
      Color(0xFFE8486B),
    ][i];
    c.group(
      x: x,
      y: 548,
      turn: -8,
      () => c
        ..line('M0 0V-42', const Color(0xFF7A4A3A), 2.4)
        ..path('M-27 -34Q0 -66 27 -34Z', color)
        ..path('M-9 -34Q0 -64 9 -34Z', Colors.white),
    );
  }
  caption(c, 78, s.l10n.sceneDistance(s.unit));
  figure(c, 206, 168, s.distanceAt(easeOut(span(t, 0.3, 3.2))));
  c.faded(span(t, 3, 3.6), () => statRow(c, 246, s.row(_runStats)));

  // Two frigate birds.
  for (final (i, y) in const [(0, 268.0), (1, 290.0)]) {
    final flap = math.sin(t * 5 + i) * 5;
    c.group(
      x: 330 - t * 34 - i * 30,
      y: y,
      () => c.stroke(
        Path()
          ..moveTo(-12, -flap)
          ..quadraticBezierTo(-5, -5, 0, 0)
          ..quadraticBezierTo(5, -5, 12, -flap),
        const Color(0xFF5C2454),
        2.4,
      ),
    );
  }

  // The promenade under your feet; a palm passes in front.
  c
    ..rect(0, 552, 360, 88, const Color(0xFFF7F1E6))
    ..group(
      () => c.shape(_calcadao, const Color(0xFF201A2A)),
      x: -(t * 160) % 120,
    )
    ..rect(0, 548, 360, 6, const Color(0xFFD9C6A6));
  // Gone before the small figures come in.
  _palm(c, 372 - t * 160, math.sin(t / 6 * tau * 2) * 3);
}

// Along the Thames

void _bus(SceneCanvas c, double x, double turn) => c.group(x: x, y: 180, () {
      const red = Color(0xFFD7263D);
      const deep = Color(0xFFA81B2E);
      const glass = Color(0xFF26354A);
      const lit = Color(0xFFFFE2A8);
      c
        ..rect(0, 0, 520, 352, red, r: 26)
        ..rect(0, 168, 520, 12, const Color(0xFFFBEBD3))
        ..rect(0, 310, 520, 42, deep, r: 12)
        ..rect(22, 34, 476, 104, glass, r: 10)
        ..rect(22, 200, 366, 92, glass, r: 10)
        ..rect(404, 200, 44, 140, glass, r: 6)
        ..rect(460, 200, 40, 84, glass, r: 8);
      for (var i = 0; i < 6; i++) {
        c.rect(30 + i * 78, 42, 70, 88, i % 3 == 1 ? lit : glass, r: 6);
        if (i > 0) c.rect(22 + i * 78, 34, 7, 104, red);
      }
      for (var i = 0; i < 5; i++) {
        c.rect(30 + i * 73, 208, 64, 76, i.isEven ? lit : glass, r: 6);
        if (i > 0) c.rect(21 + i * 73, 200, 7, 92, red);
      }
      c
        ..line('M426 204V336', red, 4)
        ..circle(506, 318, 9, const Color(0xFFFFF3C9));
      for (final w in const [96.0, 398.0]) {
        c
          ..circle(w, 350, 48, deep)
          ..circle(w, 352, 40, const Color(0xFF14161C));
        wheel(
          c,
          w,
          352,
          22,
          turn,
          spokes: 5,
          tyre: 7,
          tyreColor: const Color(0xFF8593A8),
        );
      }
    });

void paintThames(SceneCanvas c, double t, SceneStats s) {
  const sky = Color(0xFF34486B);
  const stone = Color(0xFF24324E);
  const warm = Color(0xFFFFD98A);
  c
    ..rect(0, 0, 360, 640, sky)
    ..rect(0, 150, 360, 300, const Color(0xFF4A6087))
    ..rect(0, 300, 360, 150, const Color(0xFF7488A6))
    ..rect(0, 380, 360, 70, const Color(0xFFB59FA6));
  // Slow rain clouds.
  for (final (x, y, w) in const [
    (20.0, 60.0, 150.0),
    (210.0, 34.0, 190.0),
    (330.0, 128.0, 130.0),
    (-60.0, 150.0, 140.0),
  ]) {
    c.rect(
      x - 30 + t * 8,
      y,
      w,
      24,
      const Color(0xFF3E5479),
      r: 12,
    );
  }
  // The riverside, then the clock tower.
  c
    ..path(
      'M0 450V398H18V384H30V398H58V376H64V360H68V376H96V404H150V388H156V374 '
      'H160V388H196V402H226V380H250V404H290V390H318V398H360V450Z',
      const Color(0xFF45557A),
    )
    ..group(x: 290, y: 450, () {
      c
        ..rect(-27, -300, 54, 300, stone)
        ..rect(-33, -352, 66, 76, stone)
        ..path('M-33 -352L-22 -380H22L33 -352Z', const Color(0xFF1B2740))
        ..rect(-17, -394, 34, 16, stone)
        ..path('M-19 -394L0 -438L19 -394Z', const Color(0xFF1B2740))
        ..line('M0 -438V-446', const Color(0xFF1B2740), 2.5);
      for (var i = 0; i < 4; i++) {
        c.rect(-19 + i * 10.6, -262, 5, 252, const Color(0xFF314162));
      }
      c
        ..circle(0, -314, 27, const Color(0x40FFD98A))
        ..circle(0, -314, 22, const Color(0xFFFFF0C4))
        ..group(
          () => c.line('M0 0V-16', stone, 2.4),
          y: -314,
          turn: t / 6 * 360,
        )
        ..group(
          () => c.line('M0 0V-10', stone, 3.2),
          y: -314,
          turn: 225 + t * 5,
        );
    });
  // The river, with the lights in it, and the bridge.
  c
    ..rect(0, 450, 360, 110, const Color(0xFF2C4463))
    ..path(
      'M0 418H360V436H346Q316 436 312 486H296Q290 440 244 440Q198 440 192 486 '
      'H176Q170 440 124 440Q78 440 72 486H56Q50 440 10 438H0Z',
      const Color(0xFF3F7F78),
    )
    ..rect(0, 412, 360, 7, const Color(0xFF63A79B));
  for (var i = 0; i < 4; i++) {
    final x = 4.0 + i * 120;
    c
      ..rect(x - 2, 386, 4, 28, const Color(0xFF63A79B))
      ..circle(x, 384, 12, const Color(0x38FFD98A))
      ..circle(x, 384, 5, warm);
  }
  for (var i = 0; i < 26; i++) {
    final w = 16 + 26 * noise(i + 7);
    c.rect(
      noise(i) * 360 - w / 2 + math.sin(t / 6 * tau + i) * 8,
      492 + noise(i + 50) * 62,
      w,
      2,
      i % 3 == 0 ? const Color(0xFFE2BE7C) : const Color(0xFF48658A),
      r: 1,
    );
  }
  // Another bus, far off on the bridge.
  c.group(
    () => _bus(c, 0, 0),
    x: lerp(437, -33, span(t, 2.9, 6.4)),
    y: 351,
    scaleX: -0.11,
    scaleY: 0.11,
  );
  // The wet embankment.
  c
    ..rect(0, 552, 360, 88, const Color(0xFF1D2438))
    ..rect(0, 548, 360, 7, const Color(0xFF56658A));

  // The bus wipes the figures in: they are there once it has passed.
  final bus = lerp(-560, 470, easeInOut(span(t, 0.1, 2.9)));
  final rear = bus + 30;
  c.canvas
    ..save()
    ..clipRect(Rect.fromLTRB(0, 0, math.max(0, rear), 640));
  caption(c, 178, s.l10n.sceneDistance(s.unit));
  figure(c, 306, 168, s.distanceAt(easeOut(span(t, 0.4, 3.3))));
  c.canvas.restore();
  c.faded(span(t, 3, 3.6), () => statRow(c, 350, s.row(_runStats)));
  if (bus < 380) {
    c.rect(bus + 20, 566, 500, 12, const Color(0x66000000), r: 6);
    _bus(c, bus, bus * 1.6);
  }
  // Its red light on the wet road.
  for (var i = 0; i < 12; i++) {
    final x = bus + 30 + i * 42;
    c.rect(x, 584 + noise(i) * 34, 34, 3, const Color(0x80D7263D), r: 1.5);
  }
  final rain = Path();
  for (var i = 0; i < 46; i++) {
    final falls = 5 + (noise(i) * 3).floor();
    final y = ((noise(i + 10) + t / 6 * falls) % 1) * 720 - 40;
    final x = noise(i + 20) * 420 - (y * 0.12);
    rain
      ..moveTo(x, y)
      ..lineTo(x - 2.6, y + 20);
  }
  c.stroke(rain, const Color(0x66DCE8F7), 1.3);
}

// First Snow

void _bareTree(SceneCanvas c, double x, double y, double k) {
  const wood = Color(0xFF0D1630);
  c.group(x: x, y: y, scaleX: k, () {
    c
      ..line('M0 0Q4 -70 0 -150', wood, 13)
      ..line(
        'M1 -80Q30 -110 46 -160M0 -108Q-30 -130 -46 -184M0 -146Q12 -190 8 -240 '
        'M-2 -146Q-16 -176 -20 -226',
        wood,
        7,
      )
      ..line(
        'M32 -128Q56 -140 74 -170M42 -152Q40 -180 52 -206M-28 -144 '
        'Q-56 -152 -74 -180M-42 -174Q-40 -200 -54 -226M8 -200Q26 -216 34 -246 '
        'M-18 -206Q-34 -230 -32 -256',
        wood,
        3.4,
      )
      // Snow along the boughs.
      ..line(
        'M4 -88Q30 -116 43 -156M-3 -114Q-30 -136 -44 -180',
        const Color(0xFFE6EEFF),
        2.6,
      );
  });
}

void paintFirstSnow(SceneCanvas c, double t, SceneStats s) {
  final p = easeOut(span(t, 0.3, 3.2));
  final settled = easeInOut(span(t, 0.8, 5));
  const gold = Color(0xFFFFB84D);
  c
    ..rect(0, 0, 360, 640, const Color(0xFF1A2754))
    ..rect(0, 200, 360, 440, const Color(0xFF24356B))
    ..rect(0, 350, 360, 290, const Color(0xFF324784));
  for (var i = 0; i < 9; i++) {
    pine(
      c,
      i * 46 - 8,
      470,
      70 + 50 * noise(i + 3),
      const Color(0xFF22336A),
      snow: const Color(0xFF5A70B0),
    );
  }
  _bareTree(c, 20, 530, 1.15);
  _bareTree(c, 350, 520, 1);
  snowfall(c, t, count: 46, size: 1.6, color: const Color(0x99C9D8FF), seed: 1);

  // The snow lies on the figures: the same text, higher, behind them.
  final text = s.distanceAt(p);
  caption(c, 92, s.l10n.sceneDistance(s.unit), color: const Color(0xFFDCE6FF));
  final deep = 8 * settled;
  for (var d = 2.0; d <= deep; d += 2) {
    figure(c, 244 - d, 178, text);
  }
  figure(c, 244, 178, text, color: gold);
  c.faded(span(t, 3, 3.6), () => statRow(c, 292, s.row(_runStats)));

  // The path, its lamps, and the ground turning white.
  final ground = 500 - 14 * settled;
  c
    ..group(
      () => c.path(
        'M0 14Q90 -14 190 8T360 0V160H0Z',
        const Color(0xFFAFC1EC),
      ),
      y: ground,
    )
    ..group(
      () => c.path(
        'M0 62Q110 22 220 50T360 40V160H0Z',
        const Color(0xFFDDE7FF),
      ),
      y: ground,
    )
    ..group(
      () => c.path(
        'M170 14Q150 50 196 78Q240 106 180 160 '
        'H320Q330 100 250 74Q196 52 186 10Z',
        const Color(0xFF8DA3D8),
      ),
      y: ground,
    );
  for (final (x, y, k) in const [(252.0, 528.0, 0.62), (84.0, 590.0, 1.0)]) {
    c.group(x: x, y: y, scaleX: k, () {
      const post = Color(0xFF0D1630);
      c
        ..circle(0, -186, 74, const Color(0x1FFFCF7A))
        ..circle(0, -186, 42, const Color(0x33FFCF7A))
        ..ellipse(0, 4, 66, 12, const Color(0x66FFE2A8))
        ..rect(-4, -168, 8, 172, post)
        ..rect(-9, -6, 18, 10, post, r: 2)
        ..path('M-15 -206H15L10 -168H-10Z', const Color(0xFFFFE6AE))
        ..path('M-19 -205L0 -222L19 -205Z', post)
        ..group(
          () => c.path('M-20 0Q-12 -12 0 -20Q12 -12 20 0Z', Colors.white),
          y: -206,
          scaleX: 1,
          scaleY: 0.2 + 0.8 * settled,
        );
    });
  }
  snowfall(c, t, size: 3.4);
}

// Sunflower Sun

/// [count] petals from [r] out to [tip], as one shape.
Path _petals(int count, double r, double tip, double width) {
  final path = Path();
  final mid = (r + tip) / 2;
  for (var i = 0; i < count; i++) {
    final a = i * tau / count;
    Offset at(double out, double side) => Offset(
          math.cos(a) * out - math.sin(a) * side,
          math.sin(a) * out + math.cos(a) * side,
        );
    final from = at(r, 0);
    final to = at(tip, 0);
    final left = at(mid, width);
    final right = at(mid, -width);
    path
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(left.dx, left.dy, to.dx, to.dy)
      ..quadraticBezierTo(right.dx, right.dy, from.dx, from.dy)
      ..close();
  }
  return path;
}

final Path _smallBack = _petals(15, 8, 31, 8);
final Path _smallFront = _petals(15, 8, 27, 7);

/// A sunflower of the field, its head about 60 across, on a tall stem.
void _sunflower(SceneCanvas c, double lean) {
  c
    ..line('M0 0V130', const Color(0xFF3D8B3D), 6)
    ..path('M0 62Q-30 30 -46 50Q-34 76 0 70Z', const Color(0xFF2F7A37))
    ..path('M0 84Q30 50 48 70Q34 98 0 92Z', const Color(0xFF4A9C45))
    ..group(turn: lean, () {
      c
        ..shape(_smallBack, const Color(0xFFF29A12))
        ..group(
          () => c.shape(_smallFront, const Color(0xFFFFCB2E)),
          turn: 12,
        )
        ..circle(0, 0, 13.5, const Color(0xFF5A2E16))
        ..circle(0, 0, 8, const Color(0xFF3B1C0E));
    });
}

void _bee(SceneCanvas c, double t) {
  final flap = 0.45 + 0.55 * math.sin(t * 34).abs();
  c
    ..group(
      () => c.ellipse(0, -8, 5, 9, const Color(0xCCFFFFFF)),
      x: -2,
      y: -5,
      turn: -24,
      scaleX: 1,
      scaleY: flap,
    )
    ..group(
      () => c.ellipse(0, -8, 5, 9, const Color(0xE6FFFFFF)),
      x: 4,
      y: -5,
      turn: 18,
      scaleX: 1,
      scaleY: flap,
    )
    ..ellipse(0, 0, 13, 8.5, const Color(0xFFFFC21A))
    ..rect(-6, -7.6, 4, 15.2, const Color(0xFF2A1A10), r: 1.5)
    ..rect(1, -8, 4, 16, const Color(0xFF2A1A10), r: 1.5)
    ..circle(12, -1, 5.5, const Color(0xFF2A1A10))
    ..circle(14, -2.5, 1.4, Colors.white);
}

final Path _bigBack = _petals(21, 92, 172, 25);
final Path _bigMiddle = _petals(21, 92, 160, 22);
final Path _bigVeins = () {
  final path = Path();
  for (var i = 0; i < 21; i++) {
    final a = i * tau / 21;
    path
      ..moveTo(math.cos(a) * 112, math.sin(a) * 112)
      ..lineTo(math.cos(a) * 140, math.sin(a) * 140);
  }
  return path;
}();

void paintSunflower(SceneCanvas c, double t, SceneStats s) {
  // The flower comes up over the field as the sun would.
  final up = easeOut(span(t, 0, 2));
  final open = easeInOut(span(t, 0.3, 2.4));
  final centre = lerp(420, 222, up);
  Color day(int from, int to) =>
      Color.lerp(Color(from), Color(to), easeInOut(span(t, 0, 2.4)))!;
  c
    ..rect(0, 0, 360, 640, day(0xFF1C4F93, 0xFF1B7FC2))
    ..rect(0, 250, 360, 200, day(0xFF3A6BA8, 0xFF3C9DD6));
  c.group(x: 180, y: centre, turn: t * 5, () {
    final rays = Path();
    for (var i = 0; i < 12; i++) {
      final a = i * tau / 12;
      rays
        ..moveTo(0, 0)
        ..lineTo(math.cos(a - 0.13) * 560, math.sin(a - 0.13) * 560)
        ..lineTo(math.cos(a + 0.13) * 560, math.sin(a + 0.13) * 560)
        ..close();
    }
    c.shape(rays, Color.fromRGBO(255, 255, 255, 0.1 * up));
  });

  c.group(x: 180, y: centre, () {
    final k = 0.8 + 0.2 * open;
    c
      ..group(turn: t * 4, scaleX: k, () {
        c.shape(_bigBack, const Color(0xFFEF8F0E));
      })
      ..group(turn: t * 4 + 8.6, scaleX: k * (0.9 + 0.1 * open), () {
        c
          ..shape(_bigMiddle, const Color(0xFFFFC928))
          ..stroke(_bigVeins, const Color(0xFFF2A516), 2.4);
      })
      ..circle(0, 0, 117, const Color(0xFF7A3F1A))
      ..circle(0, 0, 112, const Color(0xFF4A2411));
    // Seeds in the order a sunflower sets them; they ripen outwards in
    // step with the distance. The middle stays plain, behind the figures.
    final ripe = easeOut(span(t, 0.6, 3.4));
    final dark = Path();
    final gold = Path();
    for (var i = 190; i < 330; i++) {
      final r = 6.05 * math.sqrt(i);
      final a = i * 2.399963;
      final seed = Rect.fromCircle(
        center: Offset(math.cos(a) * r, math.sin(a) * r),
        radius: 2.9,
      );
      ((i - 190) / 140 < ripe ? gold : dark).addOval(seed);
    }
    c
      ..shape(dark, const Color(0xFF6B3818))
      ..shape(gold, const Color(0xFFE39A2B))
      ..circle(0, 0, 82, const Color(0xFF38190B));
  });
  caption(
    c,
    centre - 40,
    s.l10n.sceneDistance(s.unit),
    maxWidth: 116,
    color: const Color(0xFFFFD86B),
  );
  figure(
    c,
    centre + 36,
    92,
    s.distanceAt(easeOut(span(t, 0.6, 3.4))),
    x: 178,
    maxWidth: 150,
  );

  // The hill it rises from, with the other figures on it.
  c
    ..path('M0 412Q90 384 190 400T360 392V640H0Z', const Color(0xFF1F6B3A))
    ..path('M0 424Q100 398 200 412T360 406V640H0Z', const Color(0xFF17592F))
    ..faded(
      span(t, 2.4, 3),
      () => statRow(
        c,
        450,
        s.row([Metric.time, Metric.rate, Metric.heartRate]),
        size: 36,
      ),
    );
  // The field, row by row, passing as you run.
  for (final (row, (y, k, gap, passing)) in const [
    (500.0, 0.44, 30.0, 4),
    (526.0, 0.68, 46.0, 4),
    (562.0, 1.02, 68.0, 4),
    (612.0, 1.5, 100.0, 4),
  ].indexed) {
    c.rect(
      0,
      y + 8 * k,
      360,
      640 - y,
      const [
        Color(0xFF1D6635),
        Color(0xFF1A5E31),
        Color(0xFF16532B),
        Color(0xFF124524),
      ][row],
    );
    final move = t / 6 * passing * gap;
    for (var i = -1; i < 360 / gap + 6; i++) {
      // Numbered by flower, not by place, so none changes as it passes.
      final n = i + (move / gap).floor();
      final x = i * gap - move % gap + row * 13;
      if (x < -60 || x > 420) continue;
      final seed = n % 4 + row * 10;
      c.group(
        () => _sunflower(c, math.sin(t / 6 * tau * 2 + n) * 7),
        x: x,
        y: y - noise(seed) * 12 * k + math.sin(t / 6 * tau * 2 + n) * 1.5,
        turn: math.sin(t / 6 * tau + n * 0.8) * 3,
        scaleX: k * (0.9 + noise(seed + 0.5) * 0.2),
      );
    }
  }
  for (final (i, from, to, k) in const [
    (0, Offset(420, 330), Offset(318, 66), 1.25),
    (1, Offset(410, 366), Offset(44, 372), 1.0),
    (2, Offset(-60, 120), Offset(40, 96), 0.85),
  ]) {
    final fly = easeInOut(span(t, 0.5 + i * 0.5, 4.2 + i * 0.3));
    c.group(
      () => _bee(c, t + i),
      x: lerp(from.dx, to.dx, fly) + math.sin(t * 2.4 + i * 2) * 8,
      y: lerp(from.dy, to.dy, fly) + math.sin(t * 4.1 + i) * 9,
      turn: math.sin(t * 2 + i) * 10,
      scaleX: from.dx > to.dx ? -k : k,
      scaleY: k,
    );
  }
}
