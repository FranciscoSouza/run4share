import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

// The first seven moving scenes (design canvas, 8 Dec 2026), drawn by
// run4share: no people, no footage, no brands. Each paints the moment [t]
// (0 to 6 seconds) with the activity's figures inside the scene, some
// things passing in front of them. Numbers are the design's. The later
// ones are in scenes_<sport>.dart.

const _ink = Color(0xFF0D0C0A);

// 1 · Above the Clouds

void _cloud(SceneCanvas c, double x, double y, double s) => c.group(
      () => c
        ..path(
          'M8 62 Q-10 60 -4 42 Q0 28 18 30 Q20 6 46 8 Q60 -12 84 2 '
          'Q106 -4 112 18 Q138 16 138 40 Q140 62 118 62Z',
          const Color(0xFFF7FAFD),
        )
        ..path(
          'M8 62 Q-6 60 -5 48 Q30 58 60 48 Q96 56 137 46 Q136 62 118 62Z',
          const Color(0xFFCFDDEC),
        ),
      x: x,
      y: y,
      scaleX: s,
    );

void paintClouds(SceneCanvas c, double t, SceneStats s) {
  // This scene was drawn 270 wide.
  c.group(scaleX: 360 / 270, () {
    c
      ..rect(0, 0, 270, 481, const Color(0xFF2F78D0))
      ..rect(0, 200, 270, 281, const Color(0xFF4A92E0))
      ..rect(0, 360, 270, 121, const Color(0xFF6BABEA));
    _cloud(c, 60 + t * 5, 50, 0.6);
    c.faded(span(t, 0.6, 0.9), () {
      c
        ..text(
          26,
          200,
          104,
          s.distanceAt(easeOut(span(t, 0.8, 3))),
          weight: FontWeight.w800,
          italic: true,
          align: TextAlign.start,
          maxWidth: 228,
        )
        ..text(
          30,
          225,
          11,
          s.l10n.sceneDistance(s.unit),
          weight: FontWeight.w600,
          align: TextAlign.start,
          spacing: 2,
        );
    });
    c.faded(span(t, 2.8, 3.4), () {
      final row = s.row([Metric.time, Metric.rate, Metric.heartRate]);
      for (final (i, stat) in row.indexed) {
        final x = 30.0 + i * 83;
        c
          ..text(x, 262, 26, stat.value, align: TextAlign.start, maxWidth: 76)
          ..text(
            x,
            275,
            9,
            stat.label,
            weight: FontWeight.w600,
            align: TextAlign.start,
            spacing: 1,
            maxWidth: 76,
          );
      }
    });
    // In front of the figures.
    _cloud(c, 150 + t * 26 - 60, 110, 1.25);
    _cloud(c, -175 + t * 28, 284, 1.1);
    _cloud(c, -30, 395, 1.4);
    _cloud(c, 120, 415, 1.3);
    _cloud(c, 40, 440, 1.5);
  });
}

// 2 · Lift Off

void _plates(SceneCanvas c, {required bool left}) {
  for (final (x, w, h, color) in const [
    (-8.0, 24.0, 190.0, Color(0xFFE5484D)),
    (18.0, 18.0, 160.0, Color(0xFFF59A1F)),
    (38.0, 12.0, 116.0, Color(0xFFF4F1EC)),
  ]) {
    c.rect(left ? x : 360 - x - w, -h / 2, w, h, color, r: 5);
  }
}

void paintLift(SceneCanvas c, double t, SceneStats s) {
  // Height of the bar (0 floor, 1 top) and its bend, over three lifts; the
  // third stays up.
  var height = 0.0;
  var bend = 0.0;
  for (final (up, top, down, floor) in const [
    (0.5, 1.1, 1.5, 1.9),
    (2.0, 2.6, 3.0, 3.4),
    (3.5, 4.2, 9.0, 10.0),
  ]) {
    if (t < up || t >= floor) continue;
    if (t < top) {
      final q = (t - up) / (top - up);
      height = easeInOut(q);
      bend = math.sin(q * tau) * 12;
    } else if (t < down) {
      height = 1;
    } else {
      final q = (t - down) / (floor - down);
      height = 1 - q * q;
      bend = q * 6;
    }
  }
  // Dust, and the figure squashed, for half a second after each landing.
  final landing = [
    for (final at in const [1.9, 3.4])
      if (t >= at) math.max<double>(0, 1 - (t - at) / 0.5),
  ].fold<double>(0, math.max);

  const wall = Color(0xFF2B3D59);
  c
    ..rect(0, 0, 360, 640, const Color(0xFF23324A))
    ..rect(24, 0, 92, 300, wall)
    ..rect(134, 0, 92, 300, wall)
    ..rect(244, 0, 92, 300, wall)
    ..path(
      'M24 300L116 300L196 560H60Z M244 300L336 300L400 560H300Z',
      wall.withValues(alpha: 0.5),
    )
    ..rect(0, 400, 360, 10, const Color(0xFFF59A1F))
    ..rect(0, 560, 360, 80, const Color(0xFF121A27))
    ..rect(0, 560, 360, 5, const Color(0xFF33445F))
    ..faded(span(t, 4.1, 4.5), () {
      statRow(
        c,
        470,
        [
          if (s.calories > 0)
            (value: s.caloriesAt(easeOut(span(t, 4.1, 5))), label: 'KCAL'),
          ...s.row([Metric.heartRate]),
        ],
        size: 46,
        label: 13,
        spread: 140,
      );
    })
    ..faded(landing * 0.7, () {
      const dust = Color(0xFF8FA3C2);
      final out = (1 - landing) * 20;
      c
        ..ellipse(34 - out, 556, 34, 7, dust)
        ..ellipse(326 + out, 556, 34, 7, dust);
    })
    ..group(y: 465 - 195 * height, () {
      caption(c, -122, s.l10n.sceneWorkoutTime);
      c
        ..group(
          // Between the weights.
          () => figure(c, x: 178, 0, 128, s.time, maxWidth: 250),
          y: -14 - bend * 0.5,
          scaleY: 1 - landing * 0.1,
        )
        ..stroke(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(180, -bend, 360, 0),
          const Color(0xFFC9D3E2),
          10,
        );
      _plates(c, left: true);
      _plates(c, left: false);
    });
}

// 3 · Road to the Summit

const _trail = [
  Offset(60, 560),
  Offset(176, 520),
  Offset(112, 478),
  Offset(232, 440),
  Offset(150, 400),
  Offset(236, 366),
  Offset(176, 334),
  Offset(214, 306),
  Offset(192, 262),
];

void paintSummit(SceneCanvas c, double t, SceneStats s) {
  final p = easeInOut(span(t, 0.5, 4));
  final metric = (Path()..addPolygon(_trail, false)).computeMetrics().single;
  final done = metric.length * p;
  final at = metric.getTangentForOffset(done)!.position;
  final sun = 400 - 66 * p;
  const sand = Color(0xFFFFF1E3);
  const gold = Color(0xFFFFC145);
  c
    ..rect(0, 0, 360, 640, const Color(0xFFF08A5D))
    ..rect(0, 0, 360, 150, const Color(0xFFD9626A))
    ..rect(0, 150, 360, 90, const Color(0xFFE5765F))
    ..circle(286, sun, 84, const Color(0xFFF7A668))
    ..circle(286, sun, 48, const Color(0xFFFFE0A3))
    ..path(
      'M0 400L70 320L120 366L190 300L270 372L330 318L360 344V640H0Z',
      const Color(0xFFA9506B),
    )
    ..path(
      'M-40 640L80 430L130 372L192 262L246 340L300 420L400 560V640Z',
      const Color(0xFF4A2F5C),
    )
    ..path(
      'M192 262L246 340L300 420L400 560V640H250L214 470L236 400L200 350Z',
      const Color(0xFF3A2449),
    )
    ..path(
      'M192 262L154 329L172 322L184 340L200 318L216 338L236 326Z',
      sand,
    )
    ..path(
      'M0 600L80 548L170 590L260 556L360 604V640H0Z',
      const Color(0xFF24162F),
    );
  for (var d = 0.0; d < metric.length; d += 12) {
    final dot = metric.getTangentForOffset(d)!.position;
    c.circle(dot.dx, dot.dy, 2.5, sand.withValues(alpha: 0.28));
  }
  if (done > 0) c.stroke(metric.extractPath(0, done), gold, 7);
  c
    ..group(
      () => c
        ..line('M0 0V-46', Colors.white, 4)
        ..path('M2 -46L34 -36L2 -25Z', gold),
      x: 192,
      y: 262,
      scaleX: easeOut(span(t, 4, 4.5)),
    )
    ..circle(at.dx, at.dy, 17, gold.withValues(alpha: 0.3))
    ..circle(at.dx, at.dy, 9, Colors.white);
  caption(c, 84, s.l10n.sceneClimbed(s.unit));
  figure(c, x: 176, 188, 126, s.climbAt(p));
  c.faded(
    span(t, 4, 4.6),
    () => statRow(
      c,
      226,
      s.row([Metric.distance, Metric.time]),
      size: 28,
      spread: 180,
    ),
  );
}

// 4 · In Bloom

const _flowers = [
  // Where, how tall, petal size, petals, middle.
  (10.0, 322.0, 42.0, Color(0xFFFF7F9E), Color(0xFFFFD166)),
  (356.0, 346.0, 44.0, Color(0xFFFFC145), Color(0xFF8A4B14)),
  (112.0, 150.0, 38.0, Color(0xFFFFF4E6), Color(0xFFF5A623)),
  (256.0, 172.0, 42.0, Color(0xFFF25C78), Color(0xFFFFE08A)),
  (184.0, 204.0, 42.0, Color(0xFFFFB7C8), Color(0xFFE8843C)),
  (40.0, 130.0, 36.0, Color(0xFFFFC145), Color(0xFF8A4B14)),
  (326.0, 104.0, 36.0, Color(0xFFFFF4E6), Color(0xFFF5A623)),
];

void paintBloom(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF2F8F83))
    ..circle(262, 150, 150, const Color(0xFF3B9D8F))
    ..circle(262, 150, 92, const Color(0xFF4BAB9B))
    ..path('M0 470Q90 410 190 452T360 430V640H0Z', const Color(0xFF23766A));
  caption(c, 92, s.l10n.sceneWalked(s.unit));
  figure(c, x: 178, 262, 200, s.distanceAt(easeOut(span(t, 0.3, 2.6))));
  c
    ..faded(
      span(t, 2.4, 3),
      () => statRow(c, 312, s.row([Metric.time, Metric.rate])),
    )
    ..path('M0 560Q110 520 220 552T360 536V640H0Z', const Color(0xFF1B5E49));
  for (final (i, (x, h, r, petals, middle)) in _flowers.indexed) {
    final grown = easeOut(span(t, 0.2 + i * 0.22, 2 + i * 0.22));
    final open = easeOut(span(t, 1.2 + i * 0.22, 2.4 + i * 0.22));
    c.group(
      x: x,
      y: 632,
      turn: math.sin(t / 6 * tau * 2 + i) * 2.6,
      scaleX: grown,
      () {
        c
          ..stroke(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(i.isEven ? 14 : -14, -h / 2, 0, -h),
            const Color(0xFF1C5138),
            7,
          )
          ..group(
            () => c.path(
              'M0 0q34 -30 52 -8q-22 24 -52 8z',
              const Color(0xFF2E7A50),
            ),
            x: 2,
            y: -h * 0.35,
          )
          ..group(
            () => c.path(
              'M0 0q-34 -26 -50 -4q24 20 50 4z',
              const Color(0xFF256843),
            ),
            x: 2,
            y: -h * 0.5,
          )
          ..group(y: -h, turn: (1 - open) * -80, scaleX: open, () {
            for (var k = 0; k < 7; k++) {
              c.group(
                () => c.ellipse(0, -r * 0.95, r * 0.46, r * 0.8, petals),
                turn: k * 360 / 7,
              );
            }
            c.circle(0, 0, r * 0.42, middle);
          });
      },
    );
  }
  c.path('M0 606Q120 584 240 604T360 598V640H0Z', const Color(0xFF123F31));
  // Petals on the wind.
  for (var i = 0; i < 7; i++) {
    final q = (t / 6 + i / 7) % 1;
    c.group(
      () => c.ellipse(0, 0, 8, 4.5, const Color(0xFFFFD3DD)),
      x: 380 - q * 420 + math.sin(q * 9 + i) * 14,
      y: 60 + i * 52 + q * 170,
      turn: q * 500 + i * 40,
    );
  }
}

// 5 · City Lights

/// The near buildings' lit windows in six groups, switched on one after
/// another as the kilometres count.
final List<Path> _windows = () {
  final random = math.Random(7);
  final groups = [for (var i = 0; i < 6; i++) Path()];
  void window(double x, double y) =>
      groups[random.nextInt(6)].addRect(Rect.fromLTWH(x, y, 8, 12));
  for (final (i, h) in _near.indexed) {
    for (var x = i * 60 + 9; x < i * 60 + 46; x += 16) {
      for (var y = 500 - h + 14; y < 488; y += 24) {
        if (random.nextDouble() < 0.62) window(x.toDouble(), y.toDouble());
      }
    }
  }
  for (var x = 350.0; x < 396; x += 17) {
    for (var y = 100.0; y < 480; y += 25) {
      window(x, y);
    }
  }
  return groups;
}();

const _near = [150, 96, 178, 120, 210, 88, 160, 130, 190, 104, 142, 170];
const _far = [210, 260, 190, 240, 280, 220, 250, 200];

void paintCity(SceneCanvas c, double t, SceneStats s) {
  final p = easeOut(span(t, 0.3, 3.4));
  const night = Color(0xFF0E1238);
  const star = Color(0xFF8E9BE0);
  const post = Color(0xFF0A0D24);
  const edge = Color(0xFF3A459E);
  c
    ..rect(0, 0, 360, 640, night)
    ..circle(66, 66, 24, const Color(0xFFF4F1EC))
    ..circle(77, 59, 21, night)
    ..circle(150, 40, 1.5, star)
    ..circle(220, 66, 1.5, star)
    ..circle(310, 36, 2, star)
    ..circle(336, 96, 1.5, star)
    ..circle(20, 130, 1.5, star);
  for (final tile in const [0, 360]) {
    for (final (i, h) in _far.indexed) {
      c.rect(
        tile + i * 45 - t * 60,
        500.0 - h,
        42,
        h.toDouble(),
        const Color(0xFF1A2158),
      );
    }
  }
  // The sign flickers on.
  c.faded(t < 0.5 && math.sin(t * 60) <= 0 ? 0.35 : 1, () {
    caption(
      c,
      118,
      s.l10n.sceneDistance(s.unit),
      color: const Color(0xFFFFD9A0),
    );
    figure(
      c,
      x: 176,
      262,
      178,
      s.distanceAt(p),
      color: const Color(0xFFFFB74D),
    );
  });
  for (final tile in const [0, 720]) {
    c.group(x: tile - t * 120, () {
      for (final (i, h) in _near.indexed) {
        c.rect(i * 60, 500.0 - h, 57, h.toDouble(), const Color(0xFF27307A));
      }
      // The tower that passes in front of the figure.
      c
        ..rect(340, 84, 66, 420, const Color(0xFF323C92))
        ..line('M373 84V44', const Color(0xFF323C92), 6)
        ..circle(373, 42, 5, const Color(0xFFFF5C6C));
      for (final (i, windows) in _windows.indexed) {
        c.shape(
          windows,
          const Color(0xFFFFD27A).withValues(alpha: p * 6 > i + 0.4 ? 1 : 0.08),
        );
      }
    });
  }
  c
    ..rect(0, 498, 360, 142, const Color(0xFF141942))
    ..rect(0, 498, 360, 6, edge);
  for (var x = 40.0; x < 700; x += 240) {
    c.group(x: x - (t * 240) % 240, () {
      c
        ..circle(30, 404, 34, const Color(0x29FFB74D))
        ..line('M0 572V400H26', post, 6)
        ..rect(18, 400, 24, 7, const Color(0xFFFFE3B0), r: 3);
    });
  }
  c.rect(0, 572, 360, 68, post);
  for (var x = -120.0; x < 520; x += 60) {
    c.rect(x - (t * 240) % 60, 577.5, 34, 3, edge);
  }
  c.faded(
    span(t, 3.2, 3.8),
    () => statRow(
      c,
      536,
      s.row([Metric.time, Metric.rate, Metric.heartRate]),
      size: 30,
    ),
  );
}

// 6 · Open Road

void paintRoad(SceneCanvas c, double t, SceneStats s) {
  const verge = Color(0xFF6BA04B);
  const white = Color(0xFFF4F1EC);
  // Depth 0 (horizon) to 1 (under the wheel).
  double near(double z) => math.pow(z, 2.4).toDouble();
  double y(double z) => 352 + 288 * near(z);

  c
    ..rect(0, 0, 360, 640, const Color(0xFF2B8FC9))
    ..rect(0, 180, 360, 220, const Color(0xFF58ACDA))
    ..circle(46, 314, 36, const Color(0xFFFFE7A8))
    ..group(
      () => c.path(
        'M-60 350L10 292L80 330L170 268L262 326L340 282L430 350V400H-60Z',
        const Color(0xFF3C7FA6),
      ),
      x: math.sin(t / 6 * tau) * 16,
    )
    ..path('M-10 356Q80 306 180 344T370 330V640H-10Z', verge)
    ..path(
      'M0 372Q120 350 180 352T360 372V640H0Z',
      const Color(0xFF83B558),
    );
  // 14 steps in 6 seconds, so stripes and posts loop without a jump.
  final steps = [for (var k = 0; k < 7; k++) ((k + t / 6 * 14) % 7) / 7];
  final stripes = Path();
  final posts = Path();
  final caps = Path();
  for (final z in steps) {
    final z2 = math.min<double>(1.1, z + 0.06);
    final a = 0.6 + 7 * near(z);
    final b = 0.6 + 7 * near(z2);
    stripes.addPolygon(
      [
        Offset(180 - a, y(z)),
        Offset(180 + a, y(z)),
        Offset(180 + b, y(z2)),
        Offset(180 - b, y(z2)),
      ],
      true,
    );
    for (final side in const [-1, 1]) {
      final x = 180 + side * (8 + 262 * near(z));
      final h = 3 + 78 * near(z);
      final w = 0.7 + 8 * near(z);
      posts.addRect(Rect.fromLTWH(x - w / 2, y(z) - h, w, h));
      caps.addRect(Rect.fromLTWH(x - w / 2, y(z) - h, w, h * 0.24));
    }
  }
  c
    ..path('M174 350H186L420 640H-60Z', const Color(0xFF4A4F5C))
    ..path(
      'M174 350L-60 640H-36L175 350ZM186 350L420 640H396L185 350Z',
      white,
    )
    ..shape(stripes, const Color(0xFFFFD166))
    ..shape(posts, white)
    ..shape(caps, const Color(0xFFE5484D));
  caption(c, 84, s.l10n.sceneRidden(s.unit));
  figure(
    c,
    x: 176,
    216,
    160,
    s.distanceAt(easeOut(span(t, 0.3, 3.2)), decimals: 1),
  );
  final speed = s.stat(Metric.rate);
  c
    ..faded(
      span(t, 3, 3.6),
      () => statRow(c, 254, s.row([Metric.time, Metric.rate]), spread: 124),
    )
    // The handlebars, swaying around the stem.
    ..group(
      x: 180,
      y: 660,
      turn: math.sin(t / 6 * tau * 3) * 1.6,
      () => c.group(x: -180, y: -660, () {
        c
          ..rect(168, 548, 24, 110, const Color(0xFF14161C))
          ..line(
            'M58 640Q14 560 62 540Q110 534 180 540Q250 534 298 540 '
            'Q346 560 302 640',
            const Color(0xFF1E2129),
            19,
          )
          ..line(
            'M58 636Q18 562 60 541M302 636Q342 562 300 541',
            const Color(0xFF0077BD),
            19,
          )
          ..rect(142, 482, 76, 68, _ink, r: 12)
          ..rect(149, 489, 62, 54, const Color(0xFFD7E8D0), r: 7);
        // The activity's average: the real figure, so it doesn't move.
        if (speed != null) {
          c
            ..text(
              180,
              520,
              27,
              speed.value,
              color: const Color(0xFF14161C),
              maxWidth: 54,
            )
            ..text(
              180,
              535,
              10,
              speed.label,
              weight: FontWeight.w600,
              spacing: 1,
              color: const Color(0xFF14161C),
              maxWidth: 54,
            );
        }
      }),
    );
}

// 7 · Tide Line

const _sandInk = Color(0xFF7A5A30);

/// Written in the sand: a light edge, then the dark figure.
void _engraved(
  SceneCanvas c,
  double x,
  double y,
  double size,
  String text, {
  FontWeight weight = FontWeight.w700,
  bool italic = false,
  double spacing = 0,
  double maxWidth = 324,
}) {
  for (final (dx, dy, color) in const [
    (1.5, 2.5, Color(0xFFF8E7C4)),
    (0.0, 0.0, _sandInk),
  ]) {
    c.text(
      x + dx,
      y + dy,
      size,
      text,
      weight: weight,
      italic: italic,
      spacing: spacing,
      color: color,
      maxWidth: maxWidth,
    );
  }
}

void paintTide(SceneCanvas c, double t, SceneStats s) {
  const peak = 530.0;
  const rest = 186.0;
  // The water's edge: in over the sand, then out again.
  final edge = t < 2
      ? 120 + (peak - 120) * easeOut(span(t, 0.2, 2))
      : t <= 4.1
          ? peak - (peak - rest) * easeInOut(span(t, 2.1, 4.1))
          : rest + math.sin((t - 4.1) * 1.6) * 10;
  Path water(double y, double a, double phase) {
    final path = Path()
      ..moveTo(0, -10)
      ..lineTo(360, -10);
    for (var x = 360.0; x >= 0; x -= 10) {
      path.lineTo(
        x,
        y +
            a * math.sin(x / 58 + phase) +
            a * 0.5 * math.sin(x / 23 + phase * 2),
      );
    }
    return path..close();
  }

  c.rect(0, 0, 360, 640, const Color(0xFFE9CF9C));
  for (final (x, y, r) in const [
    (40.0, 300.0, 2.0),
    (310.0, 350.0, 2.5),
    (90.0, 520.0, 2.0),
    (220.0, 600.0, 2.5),
    (330.0, 500.0, 2.0),
    (150.0, 200.0, 2.0),
    (24.0, 440.0, 2.5),
  ]) {
    c.circle(x, y, r, const Color(0xFFD9BB83));
  }
  if (t > 2) {
    // Wet sand, drying; the wave leaves the figures behind.
    c.shape(
      water(peak + 14, 13, 2),
      const Color(0xFFCFAE76).withValues(alpha: 1 - 0.55 * span(t, 3.6, 6)),
    );
    _engraved(
      c,
      180,
      276,
      15,
      s.l10n.sceneBySea(s.unit),
      weight: FontWeight.w600,
      spacing: 3,
    );
    _engraved(
      c,
      176,
      424,
      172,
      s.distanceAt(1),
      weight: FontWeight.w800,
      italic: true,
    );
    final row = s.row([Metric.time, Metric.rate]);
    for (final (i, stat) in row.indexed) {
      final x = 180 + (i - (row.length - 1) / 2) * 132;
      _engraved(c, x, 474, 34, stat.value, maxWidth: 122);
      _engraved(
        c,
        x,
        492,
        12,
        stat.label,
        weight: FontWeight.w600,
        spacing: 1.4,
        maxWidth: 122,
      );
    }
  }
  for (final (x, y, side) in const [
    (56.0, 560.0, -1.0),
    (112.0, 574.0, 1.0),
    (168.0, 556.0, -1.0),
    (224.0, 572.0, 1.0),
    (280.0, 554.0, -1.0),
  ]) {
    c.group(
      () => c.path(
        'M0 0Q12 -2 13 14Q13 24 9 32Q12 44 5 47Q-5 48 -5 36Q-9 16 -8 8 '
        'Q-6 0 0 0Z',
        const Color(0xFFC9A66E),
      ),
      x: x,
      y: y,
      turn: 8 * side,
      scaleX: side,
      scaleY: 1,
    );
  }
  final w = t / 6 * tau;
  c
    ..shape(water(edge + 12, 12, w + 0.6), const Color(0xBFDDF3F2))
    ..shape(water(edge - 4, 14, w), Colors.white)
    ..shape(water(edge - 20, 13, w), const Color(0xFF35B3BE))
    ..shape(water(edge * 0.62 - 24, 12, w + 1.4), const Color(0xFF1C8FA6))
    ..shape(water(edge * 0.3 - 20, 10, w + 2.4), const Color(0xFF14748F));
}
