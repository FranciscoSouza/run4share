import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

const List<Metric> _rideStats = [Metric.time, Metric.rate, Metric.heartRate];

// Big Air

/// A BMX bike, its middle at the origin, wheels on y = 34.
void _bmx(SceneCanvas c, double spin, double bar) {
  const frame = Color(0xFF38E4C8);
  const dark = Color(0xFF1A1030);
  for (final x in const [-38.0, 40.0]) {
    wheel(
      c,
      x,
      12,
      20,
      spin,
      tyre: 6,
      tyreColor: dark,
      spokeColor: Colors.white,
      rim: const Color(0xFFFFD23F),
    );
  }
  c
    ..line('M-38 12L-4 14L24 -18L-16 -14Z M-38 12L-16 -14', frame, 5)
    ..line('M-4 14L-19 -24', frame, 5)
    ..line('M24 -18L40 12M24 -18L21 -28', Colors.white, 4.5)
    ..path('M-32 -28Q-20 -32 -6 -26L-8 -22H-30Z', dark)
    ..circle(-4, 14, 7.5, dark)
    ..circle(-4, 14, 3, Colors.white)
    ..group(
      () => c.line('M-12 -3L12 3M-17 -3H-8M8 3H17', dark, 3.4),
      x: -4,
      y: 14,
      turn: spin,
    )
    // The bars, whipped round in the air.
    ..group(
      x: 21,
      y: -28,
      scaleX: math.cos(bar),
      scaleY: 1,
      () => c
        ..line('M0 0L-3 -16L-8 -24', Colors.white, 4)
        ..line('M-8 -24L-17 -23', dark, 5.5),
    );
}

void paintBigAir(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF4A1D7A))
    ..rect(0, 130, 360, 510, const Color(0xFF7A2A8C))
    ..rect(0, 260, 360, 380, const Color(0xFFC2417F))
    ..rect(0, 370, 360, 270, const Color(0xFFF2705E))
    ..circle(180, 524, 104, const Color(0xFFF98F5A))
    ..circle(180, 524, 74, const Color(0xFFFFCF6B));
  // Bars across the low sun.
  for (var i = 0; i < 4; i++) {
    c.rect(60, 480 + i * 18, 240, 3 + i * 1.6, const Color(0xFFF2705E));
  }
  // The city behind the park.
  c.path(
    'M0 520V452H22V436H50V470H70V418H98V462H120V480H244V450H262V424H292V466 '
    'H312V440H340V458H360V520Z',
    const Color(0xFF6A2470),
  );
  for (var i = 0; i < 14; i++) {
    final x = i < 7 ? 4 + i * 16.0 : 254 + (i - 7) * 15.0;
    c.rect(x, 476 + (i % 3) * 11, 5, 6, const Color(0xFFFFB45E));
  }

  caption(c, 226, s.l10n.sceneRidden(s.unit));
  figure(
    c,
    348,
    160,
    s.distanceAt(easeOut(span(t, 0.3, 3.2)), decimals: 1),
  );
  c.faded(span(t, 2.9, 3.5), () => statRow(c, 390, s.row(_rideStats)));

  // The ramps.
  const ramp = Color(0xFF2C1247);
  const edge = Color(0xFF38E4C8);
  c
    ..rect(0, 560, 360, 80, const Color(0xFF1F0C36))
    ..path('M-20 562Q66 562 96 462H66V562Z M-20 562H66V462H96', ramp)
    ..path('M-20 562Q70 560 96 462L96 562Z', ramp)
    ..path('M380 562Q290 560 264 462L264 562Z', ramp)
    ..line('M-20 562Q70 560 96 462', edge, 4)
    ..line('M380 562Q290 560 264 462', edge, 4)
    ..rect(0, 562, 360, 3, const Color(0xFF5A2A7C));
  for (var i = 0; i < 4; i++) {
    c
      ..rect(60 + i * 10.0, 530, 2, 32, const Color(0xFF4A2170))
      ..rect(272 + i * 10.0, 530, 2, 32, const Color(0xFF4A2170));
  }

  // Two jumps: a backflip, then a higher, slower one with a bar spin.
  Offset arc(double q, double top) => Offset(
        lerp(92, 268, q),
        446 - (446 - top) * 4 * q * (1 - q),
      );
  for (final (from, up, down, top, flips) in const [
    (0.2, 0.75, 2.2, 120.0, 1),
    (3.2, 3.85, 6.35, 104.0, 1),
  ]) {
    if (t < from || t > down + 0.6) continue;
    Offset at;
    double turn;
    if (t < up) {
      // In along the floor and up the transition.
      final q = math.pow(span(t, from, up), 1.2).toDouble();
      at = Offset(lerp(-90, 92, q), 530.0 - 84 * math.pow(q, 4).toDouble());
      turn = -68 * math.pow(q, 4).toDouble();
    } else if (t < down) {
      final q = span(t, up, down);
      at = arc(q, top);
      turn = lerp(-68, 68 - 360.0 * flips, easeInOut(q));
      // Where it has been.
      for (var k = 1; k < 12; k++) {
        final past = q - k * 0.022;
        if (past <= 0) break;
        final o = arc(past, top);
        c.circle(
          o.dx,
          o.dy,
          9 - k * 0.7,
          const Color(0xFFFFD23F).withValues(alpha: 0.42 - k * 0.034),
        );
      }
    } else {
      final q = span(t, down, down + 0.55);
      at = Offset(
        lerp(268, 460, q),
        446 + 84 * (1 - math.pow(1 - q, 4).toDouble()),
      );
      turn = 68 * math.pow(1 - q, 4).toDouble();
    }
    final whip = t > up && t < down && from > 1 ? span(t, up, down) * tau : 0.0;
    c.group(
      () => _bmx(c, t * 620, whip),
      x: at.dx,
      y: at.dy,
      turn: turn,
      scaleX: 1.28,
    );
  }
}

// Golden Lanes

const leafColors = [
  Color(0xFFE8612C),
  Color(0xFFF2A03D),
  Color(0xFFC63D2F),
  Color(0xFFFFCB57),
  Color(0xFF9C4A1A),
];

void paintGoldenLanes(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF1F7A8C))
    ..rect(0, 210, 360, 430, const Color(0xFF3C95A0))
    ..rect(0, 330, 360, 310, const Color(0xFF79B7AE));
  // Trees on the lane, far then near; both loop in 6 seconds.
  for (final (n, step, speed, y, r, dark) in const [
    (8, 90.0, 1, 470.0, 44.0, true),
    (6, 150.0, 2, 520.0, 66.0, false),
  ]) {
    final all = n * step;
    for (var i = 0; i < n; i++) {
      final x = (i * step - t / 6 * all * speed) % all - 100;
      if (x > 440) continue;
      final top = leafColors[(i * 2 + (dark ? 1 : 0)) % 4];
      final color =
          dark ? Color.lerp(top, const Color(0xFF79B7AE), 0.45)! : top;
      final shade = Color.lerp(color, const Color(0xFF6A2C1C), 0.25)!;
      c
        ..rect(x - r * 0.08, y - r, r * 0.16, r * 2, const Color(0xFF5B3424))
        ..circle(x, y - r * 1.9, r, color)
        ..circle(x - r * 0.62, y - r * 1.35, r * 0.72, shade)
        ..circle(x + r * 0.62, y - r * 1.4, r * 0.72, color);
    }
  }
  c
    ..rect(0, 520, 360, 120, const Color(0xFF8A5A2B))
    ..rect(0, 520, 360, 12, const Color(0xFFB8793A))
    ..rect(0, 582, 360, 58, const Color(0xFF3E3A45))
    ..rect(0, 578, 360, 5, const Color(0xFFD99A4A));
  for (var x = -120.0; x < 420; x += 90) {
    c.rect(x - (t * 300) % 90, 598, 46, 4, const Color(0x66FFFFFF));
  }

  caption(c, 78, s.l10n.sceneRidden(s.unit));
  figure(
    c,
    212,
    172,
    s.distanceAt(easeOut(span(t, 0.3, 3.2)), decimals: 1),
  );
  c.faded(span(t, 3, 3.6), () => statRow(c, 254, s.row(_rideStats)));

  // The bike, close: the front wheel whole, the frame running off the left.
  final bump = math.sin(t / 6 * tau * 8) * 1.4;
  c
    ..ellipse(214, 588, 108, 7, const Color(0x55000000))
    ..group(y: bump, () {
      const paint = Color(0xFFF4EBDD);
      const dark = Color(0xFF1C2230);
      wheel(
        c,
        214,
        476,
        104,
        t * 420,
        spokes: 18,
        tyre: 10,
        tyreColor: dark,
        spokeColor: const Color(0xFFE8EEF2),
        rim: const Color(0xFFB9C4CC),
      );
      c
        ..line('M-20 352L132 340', paint, 11)
        ..line('M-20 520L140 366', paint, 13)
        ..line('M130 318L146 372', paint, 15)
        ..line('M146 372Q162 432 214 476', const Color(0xFFD9CDB8), 9)
        ..circle(214, 476, 9, dark)
        ..line('M130 318L126 304L166 296', dark, 8)
        ..line('M166 296Q204 296 202 328Q196 352 168 350', dark, 10)
        ..line('M190 303Q206 310 202 330Q196 352 168 350', leafColors[0], 10);
    });

  // Leaves thrown up behind the wheel, some across the figure.
  for (var i = 0; i < 34; i++) {
    final q = (t / 6 * 3 + noise(i)) % 1;
    final reach = 0.5 + noise(i + 30);
    final x = 214 - 330 * q * reach;
    final y = 582 - math.sin(q * math.pi * 0.72) * (90 + 400 * noise(i + 60));
    final k = 0.5 + 0.8 * noise(i + 90);
    c.group(
      () => leaf(c, leafColors[i % 5]),
      x: x,
      y: y,
      turn: q * 700 + i * 40,
      scaleX: k * 0.4,
      scaleY: k * 0.4 * (0.45 + 0.55 * math.cos(q * 14 + i).abs()),
    );
  }
}

/// A leaf about 60 across, its middle at the origin.
void leaf(SceneCanvas c, Color color, {bool maple = false}) {
  if (maple) {
    c.path(
      'M0 -34L7 -18L16 -24L14 -8L32 -10L25 0L30 6L12 14L14 20L2 18V34H-2V18 '
      'L-14 20L-12 14L-30 6L-25 0L-32 -10L-14 -8L-16 -24L-7 -18Z',
      color,
    );
  } else {
    c
      ..path('M0 -32Q26 -8 0 30Q-26 -8 0 -32Z', color)
      ..line('M0 -20V38', const Color(0x55401808), 2.4);
  }
}

// Night Beam

void _lane(SceneCanvas c, double t, SceneStats s, {required bool lit}) {
  // The same lane twice: as the night shows it, and in the light.
  Color pick(int night, int light) => Color(lit ? light : night);
  c
    ..rect(0, 0, 360, 640, pick(0xFF080B1A, 0xFF20406A))
    ..path(
      'M0 360Q80 318 160 342T360 322V640H0Z',
      pick(0xFF0B1022, 0xFF2D6A5E),
    )
    ..path(
      'M0 400Q120 360 190 366T360 388V640H0Z',
      pick(0xFF0D1428, 0xFF3F8A62),
    )
    ..path('M172 366H188L350 640H10Z', pick(0xFF10131F, 0xFF5B6274))
    ..path(
      'M172 366L10 640H28L173 366ZM188 366L350 640H332L187 366Z',
      pick(0xFF1A2030, 0xFFF4F1EC),
    );
  for (var k = 0; k < 7; k++) {
    final z = ((k + t / 6 * 14) % 7) / 7;
    final n = math.pow(z, 2.4).toDouble();
    c.rect(
      180 - 0.8 - 5 * n,
      368 + 272 * n,
      1.6 + 10 * n,
      2 + 34 * n,
      pick(0xFF1C2233, 0xFFFFD166),
    );
  }
  // Trees leaning in on both sides.
  for (final (x, y, h) in const [
    (24.0, 470.0, 300.0),
    (340.0, 460.0, 280.0),
    (86.0, 410.0, 150.0),
    (280.0, 404.0, 140.0),
    (122.0, 384.0, 80.0),
    (240.0, 382.0, 76.0),
  ]) {
    pine(c, x, y, h, pick(0xFF0A0F1F, 0xFF1F6B52));
  }
  c.group(y: 0, () {
    final colour = pick(0xFF11172B, 0xFFFFFFFF);
    caption(c, 108, s.l10n.sceneRidden(s.unit), color: colour);
    figure(c, 244, 172, s.distanceAt(1, decimals: 1), color: colour);
    if (lit) statRow(c, 290, s.row(_rideStats));
  });
}

void paintNightBeam(SceneCanvas c, double t, SceneStats s) {
  _lane(c, t, s, lit: false);
  // Stars, and a fox's eyes that blink in the dark.
  for (var i = 0; i < 26; i++) {
    c.circle(
      noise(i) * 360,
      noise(i + 30) * 300,
      0.8 + noise(i + 60),
      const Color(0xFF6C7BB8)
          .withValues(alpha: 0.4 + 0.3 * math.sin(t * 2 + i)),
    );
  }
  // The light swings over the figures, then opens up.
  final open = easeInOut(span(t, 2.7, 3.7));
  final swing = math.sin(span(t, 0.2, 2.9) * math.pi * 2) * 128 * (1 - open);
  final cx = 180 + swing;
  final cy = lerp(206, 250, open);
  final flicker = t < 0.35 && math.sin(t * 70) < 0 ? 0.0 : 1.0;
  Path beam(double grow) {
    final r = lerp(74, 420, open) + grow;
    return Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
  }

  // The cone from the lamp up to the pool of light.
  final r = lerp(74, 420, open);
  final cone = Path()
    ..moveTo(172, 590)
    ..lineTo(cx - r * 0.98, cy + r * 0.2)
    ..lineTo(cx + r * 0.98, cy + r * 0.2)
    ..lineTo(188, 590)
    ..close();
  if (flicker > 0) {
    c.shape(cone, Color.fromRGBO(255, 236, 180, 0.13 * (1 - open)));
    for (final (grow, opacity) in const [
      (26.0, 0.3),
      (12.0, 0.4),
      (0.0, 1.0),
    ]) {
      c.canvas
        ..save()
        ..clipPath(beam(grow));
      c.faded(opacity, () => _lane(c, t, s, lit: true));
      c.canvas.restore();
    }
  }
  // Dark corners stay, once the light is full.
  if (open > 0) {
    c.canvas.drawRect(
      const Rect.fromLTWH(0, 0, 360, 640),
      Paint()
        ..shader = RadialGradient(
          radius: 1,
          colors: [
            const Color(0x00080B1A),
            const Color(0x00080B1A),
            Color.fromRGBO(8, 11, 26, 0.9 * open),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(const Rect.fromLTWH(0, -70, 360, 640)),
    );
  }
  // The lamp, on its handlebar.
  c.group(
    x: 180,
    y: 660,
    turn: swing * 0.05 + math.sin(t / 6 * tau * 3) * 0.8,
    () {
      c
        ..line(
          'M-150 -34Q-90 -62 0 -60Q90 -62 150 -34',
          const Color(0xFF1C2336),
          17,
        )
        ..line(
          'M-156 -32L-112 -51M156 -32L112 -51',
          const Color(0xFFE5484D),
          19,
        )
        ..rect(-10, -62, 20, 70, const Color(0xFF1C2336))
        ..rect(-24, -98, 48, 40, const Color(0xFF2B344C), r: 12)
        ..ellipse(0, -96, 22, 9, const Color(0xFFFFF3C9))
        ..circle(0, -72, 4, const Color(0xFF38E4C8));
    },
  );
}

// Velodrome

/// A track bike, wheels on y = 0, about 300 long.
void _trackBike(SceneCanvas c, double turn, Color frame, Color shade) {
  const dark = Color(0xFF11141C);
  const r = 60.0;
  const back = Offset(-88, -r);
  const front = Offset(92, -r);
  // Disc behind, three blades in front.
  c
    ..circle(back.dx, back.dy, r, dark)
    ..circle(back.dx, back.dy, r - 7, const Color(0xFF2A303D))
    ..group(
      x: back.dx,
      y: back.dy,
      turn: turn,
      () => c
        ..path('M0 0L-18 -48Q0 -56 18 -48Z', frame)
        ..path('M0 0L18 48Q0 56 -18 48Z', frame)
        ..circle(0, 0, 9, Colors.white),
    )
    ..stroke(
      Path()..addOval(Rect.fromCircle(center: front, radius: r - 5)),
      dark,
      11,
    )
    ..group(x: front.dx, y: front.dy, turn: turn, () {
      for (var i = 0; i < 3; i++) {
        c.group(
          () => c.path('M-7 0Q-4 -30 -13 -52H13Q4 -30 7 0Z', dark),
          turn: i * 120,
        );
      }
      c.circle(0, 0, 9, Colors.white);
    })
    // Frame, fork, saddle, aero bars.
    ..line('M-88 -60L-14 -52', shade, 9)
    ..line('M-88 -60L-36 -132', shade, 8)
    ..line('M-14 -52L-42 -152', frame, 13)
    ..line('M-38 -134L62 -140', frame, 12)
    ..line('M-14 -52L64 -132', frame, 17)
    ..line('M64 -146L92 -60', Colors.white, 10)
    ..path('M-74 -160Q-44 -168 -12 -158L-16 -150H-66Z', dark)
    ..line('M62 -148L60 -160L88 -164', dark, 9)
    ..line('M88 -164L128 -172M96 -164Q120 -156 110 -142', dark, 8)
    ..circle(-14, -52, 23, dark)
    ..circle(-14, -52, 15, Colors.white)
    ..group(
      () => c.line('M-32 0H32M-42 0H-26M26 0H42', shade, 7),
      x: -14,
      y: -52,
      turn: turn,
    );
}

void paintVelodrome(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF122B57))
    ..rect(0, 0, 360, 130, const Color(0xFF0D2148));
  // Lamps and the crowd's lights, stretched by the speed.
  for (var i = 0; i < 44; i++) {
    final speed = 2 + i % 3;
    final x = 460 - ((noise(i) + t / 6 * speed * 2) % 1) * 600;
    final y = 268 + noise(i + 50) * 120;
    c.rect(
      x,
      y,
      12 + 34 * noise(i + 90),
      4,
      const [
        Color(0xFF3E66B5),
        Color(0xFF2C4F98),
        Color(0xFFFFD166),
        Color(0xFFE76F8A),
      ][i % 9 == 0 ? 2 : (i % 7 == 0 ? 3 : i % 2)],
      r: 2,
    );
  }
  // The banking: everything on it leans with it.
  c.group(x: 180, y: 520, turn: -13, () {
    c
      ..rect(-320, -172, 640, 500, const Color(0xFFE6AE69))
      ..rect(-320, -184, 640, 14, Colors.white)
      ..rect(-320, -60, 640, 388, const Color(0xFFDB9D55))
      ..rect(-320, 70, 640, 258, const Color(0xFFCC8A43));
    // Boards flying by; 24 gaps of 60 in 6 seconds, so they loop.
    final planks = Path();
    for (var i = 0; i < 13; i++) {
      final x = i * 60 - 330 - (t * 240) % 60;
      planks
        ..moveTo(x + 60, -170)
        ..lineTo(x - 40, 200);
    }
    c
      ..stroke(planks, const Color(0x4D8A4E1B), 2)
      ..rect(-320, -62, 640, 7, const Color(0xFF2B6CC4))
      ..rect(-320, 62, 640, 7, const Color(0xFFE5484D))
      ..rect(-320, 86, 640, 7, const Color(0xFF11141C))
      ..rect(-320, 116, 640, 200, const Color(0xFF2F9BD6));

    // A rival goes by above, and is caught again.
    final rival = math.sin(span(t, 0.4, 5.6) * math.pi) * 420 - 330;
    c
      ..ellipse(rival, -70, 90, 5, const Color(0x40402008))
      ..group(
        () => _trackBike(
          c,
          t * 900,
          const Color(0xFFE5484D),
          const Color(0xFFB52F3A),
        ),
        x: rival,
        y: -72,
        scaleX: 0.62,
      );

    final push = math.sin(t / 6 * tau * 4) * 7;
    for (var i = 0; i < 7; i++) {
      final q = (t / 6 * 9 + noise(i + 5)) % 1;
      c.rect(
        -130 - q * 190,
        -130 + i * 24,
        70 + 40 * noise(i),
        3.5,
        Color.fromRGBO(255, 255, 255, 0.75 * (1 - q)),
        r: 2,
      );
    }
    c
      ..ellipse(push, 50, 150, 8, const Color(0x55402008))
      ..group(
        () => _trackBike(
          c,
          t * 900,
          const Color(0xFFFFD23F),
          const Color(0xFFE0A41C),
        ),
        x: push,
        y: 48 + math.sin(t / 6 * tau * 8) * 1.2,
      );
  });

  caption(c, 82, s.l10n.sceneRidden(s.unit));
  figure(
    c,
    212,
    170,
    s.distanceAt(easeOut(span(t, 0.3, 3.2)), decimals: 1),
  );
  c.faded(span(t, 3, 3.6), () => statRow(c, 252, s.row(_rideStats)));
}

// Tulip Fields

/// A tulip's head, 20 wide and 25 tall, standing on (0, 0).
void _tulip(SceneCanvas c, (Color, Color) tone) => c
  ..path('M-10 -23Q-4 -19 0 -25Q4 -19 10 -23Q14 0 0 0Q-14 0 -10 -23Z', tone.$1)
  ..path('M0 -25Q8 -13 0 0Q-8 -13 0 -25Z', tone.$2);

/// The colours of the field, far to near: the band's top, the height of its
/// heads, how many of them pass in 6 seconds, and its tones.
const _bands = [
  (392.0, 0.28, 8, (Color(0xFFB65BC9), Color(0xFFD58BE2))),
  (402.0, 0.38, 10, (Color(0xFFFFD23F), Color(0xFFFFE58A))),
  (416.0, 0.52, 12, (Color(0xFFFF6F91), Color(0xFFFFA3B8))),
  (434.0, 0.72, 14, (Color(0xFFFFF6EA), Color(0xFFFFDDE4))),
  (458.0, 0.98, 16, (Color(0xFFFF8A2B), Color(0xFFFFB45E))),
  (490.0, 1.3, 18, (Color(0xFFE3263E), Color(0xFFFF5A63))),
];

void _windmill(SceneCanvas c, double t) {
  c
    ..path('M-21 0L-13 -66H13L21 0Z', const Color(0xFF6B3F35))
    ..path('M4 0L3 -66H13L21 0Z', const Color(0xFF55302A))
    ..rect(-27, -30, 54, 4, const Color(0xFFF4EBDD))
    ..path('M-14 -65Q-13 -84 0 -85Q13 -84 14 -65Z', const Color(0xFF2F4A43))
    ..rect(-4, -52, 8, 11, const Color(0xFFFFF2D6), r: 1)
    ..path('M-6 0V-15Q0 -21 6 -15V0Z', const Color(0xFF2F4A43));
  // One whole turn in 6 seconds, so it loops.
  c.group(y: -70, turn: t * 60, () {
    for (var i = 0; i < 4; i++) {
      c.group(turn: i * 90, () {
        c
          ..rect(1, -56, 11, 43, const Color(0xFFFFF8EC))
          ..line(
            'M1 -13V-56H12V-13Z M1 -24H12 M1 -35H12 M1 -46H12',
            const Color(0xFF8B5A48),
            1.2,
          )
          ..line('M0 0V-57', const Color(0xFF47291F), 3);
      });
    }
    c.circle(0, 0, 4, const Color(0xFF47291F));
  });
}

/// A town bike with a basket of tulips; its wheels stand on y 0.
void _townBike(SceneCanvas c, double turn) {
  const ink = Color(0xFF14233A);
  for (final x in const [-50.0, 50.0]) {
    wheel(
      c,
      x,
      -34,
      31,
      turn,
      spokes: 12,
      tyre: 5,
      tyreColor: ink,
      spokeColor: const Color(0xFFE9EEF5),
    );
  }
  // Flowers first, so the basket holds them.
  for (final (i, tone) in const [
    (Color(0xFFFFD23F), Color(0xFFFFE58A)),
    (Color(0xFFFF6F91), Color(0xFFFFA3B8)),
    (Color(0xFFFFF6EA), Color(0xFFFFDDE4)),
    (Color(0xFFB65BC9), Color(0xFFD58BE2)),
  ].indexed) {
    c.group(x: 44 + i * 9.0, y: -100, turn: i * 13.0 - 18, () {
      c.line('M0 8V-6', const Color(0xFF2E7D43), 2.4);
      c.group(() => _tulip(c, tone), y: -5, scaleX: 0.72);
    });
  }
  c
    ..line('M-50 -34L-12 -32L32 -78 M-50 -34L-22 -78L-12 -32', ink, 5)
    ..line('M-20 -70Q8 -42 33 -72', ink, 5)
    ..line('M50 -34L30 -94Q28 -101 14 -99', ink, 5)
    ..line('M-87 -38Q-82 -73 -48 -72Q-30 -70 -20 -54', ink, 4)
    ..line('M20 -55Q34 -76 58 -70', ink, 4)
    ..line('M-76 -78H-32', ink, 4)
    ..line('M-24 -84L-22 -78', ink, 4)
    ..path('M-40 -90Q-24 -93 -8 -87Q-14 -81 -26 -82Z', const Color(0xFF9A5B34))
    ..path('M38 -100H78L72 -74H44Z', const Color(0xFFC98B4E))
    ..line('M40 -93H76 M42 -84H74', const Color(0xFF9A6230), 2)
    ..circle(-12, -32, 8, ink);
  c.group(x: -12, y: -32, turn: turn * 0.5, () {
    c
      ..line('M0 -17V17', const Color(0xFFE9EEF5), 3)
      ..rect(-7, -20, 14, 4, ink, r: 2)
      ..rect(-7, 16, 14, 4, ink, r: 2);
  });
}

void paintTulipFields(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 400, const Color(0xFF1F7FC4))
    ..rect(0, 150, 360, 250, const Color(0xFF2E8FD0))
    ..rect(0, 280, 360, 120, const Color(0xFF58AEE0))
    ..rect(0, 342, 360, 60, const Color(0xFF93CFEB));
  for (final (x, y, k) in const [
    (40.0, 330.0, 1.0),
    (236.0, 316.0, 0.7),
    (330.0, 352.0, 0.9),
  ]) {
    c.group(x: (x - t * 7 + 90) % 520 - 90, y: y, scaleX: k, () {
      c.path(
        'M-44 12Q-56 12 -54 2Q-50 -8 -36 -5Q-30 -24 -8 -20Q8 -32 24 -14 '
        'Q44 -18 48 0Q58 12 42 12Z',
        const Color(0xFFF4FBFF),
      );
    });
  }
  // The flat land's edge, two more mills far away, then the near one.
  c.path(
    'M0 396V384Q20 376 42 383T96 382T150 384T214 380T270 384T324 381T360 383 '
    'V396Z',
    const Color(0xFF3B8B6A),
  );
  for (final (x, k) in const [(58.0, 0.42), (148.0, 0.3)]) {
    c.group(() => _windmill(c, t + k * 3), x: x - t * 3, y: 391, scaleX: k);
  }
  c
    ..group(() => _windmill(c, t), x: 292 - t * 6, y: 394, scaleX: 0.9)
    ..rect(0, 390, 360, 250, const Color(0xFF2E7D43));

  for (final (b, (top, k, passing, tone)) in _bands.indexed) {
    final gap = 15 * k;
    final move = t / 6 * passing * gap * 2;
    // Leaves under the heads.
    c.rect(0, top + 9 * k, 360, 34 * k, const Color(0xFF2E7D43));
    for (var row = 0; row < 2; row++) {
      final shift = row * gap / 2;
      for (var i = -1; i < 360 / gap + 2; i++) {
        // The pattern repeats every head, so the field loops.
        final x = i * gap + shift - move % gap;
        c.group(
          x: x,
          y: top + (13 + row * 9) * k,
          turn: math.sin(t / 6 * tau * 2 + x * 0.02 + b) * 5,
          scaleX: k * 0.82,
          () {
            if (k > 0.9 && row == 1) {
              c
                ..line('M0 0V24', const Color(0xFF4FA85A), 2.6)
                ..path('M0 22Q-10 12 -8 -2Q-1 8 0 22Z', const Color(0xFF3F9950))
                ..path('M0 22Q10 12 8 0Q1 10 0 22Z', const Color(0xFF58B364));
            }
            _tulip(c, tone);
          },
        );
      }
    }
  }

  // The cycle path, and the bike on it.
  c
    ..rect(0, 538, 360, 60, const Color(0xFFB4533E))
    ..rect(0, 538, 360, 4, const Color(0xFFDDA58F))
    ..rect(0, 594, 360, 6, const Color(0xFF8F3E2E));
  for (var i = 0; i < 6; i++) {
    c.rect(
      i * 80 - (t / 6 * 16 * 80) % 80,
      566,
      36,
      4,
      const Color(0xFFFFEFE2),
      r: 2,
    );
  }
  final ride = easeOut(span(t, 0, 2.2));
  final x = lerp(-110, 174, ride) + math.sin(t * 1.4) * 4;
  c
    ..ellipse(x, 586, 92, 5, const Color(0x55401410))
    ..group(
      () => _townBike(c, (t * 213 + x) / 31 * 180 / math.pi),
      x: x,
      y: 584 + math.sin(t * 11) * 0.7,
      scaleX: 1.08,
    )
    ..rect(0, 600, 360, 40, const Color(0xFF226338));
  // Tulips beside the path, close to the eye.
  for (var i = 0; i < 11; i++) {
    final at = (i * 42 - t / 6 * 462 * 3) % 462 - 50;
    final tone = _bands[const [5, 1, 2, 5, 4, 1, 0, 5, 3, 1, 2][i]].$4;
    c.group(
      x: at,
      y: 646,
      turn: math.sin(t / 6 * tau * 3 + i) * 4 - 4,
      scaleX: 1.2 + noise(i) * 0.25,
      () {
        c
          ..line('M0 4V-18', const Color(0xFF58B364), 3.4)
          ..path('M0 4Q-15 -8 -13 -24Q-2 -12 0 4Z', const Color(0xFF3F9950))
          ..path('M0 4Q15 -6 14 -20Q2 -10 0 4Z', const Color(0xFF58B364))
          ..group(() => _tulip(c, tone), y: -16);
      },
    );
  }

  caption(c, 76, s.l10n.sceneRidden(s.unit));
  figure(c, 206, 172, s.distanceAt(easeOut(span(t, 0.3, 3.2))));
  c.faded(
    span(t, 3, 3.6),
    () => statRow(c, 259, s.row([Metric.time, Metric.rate, Metric.heartRate])),
  );
}
