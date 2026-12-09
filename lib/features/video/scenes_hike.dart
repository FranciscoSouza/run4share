import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/scenes_ride.dart'
    show leaf, leafColors;

/// Time, climb with its unit, heart rate: what the hike has.
List<SceneStat> _hikeRow(SceneStats s) => [
      ...s.row([Metric.time]),
      if (s.climb > 0)
        if (s.stat(Metric.elevation) case final climb?)
          (
            value: '${s.climbAt(1)} ${s.data.stats[Metric.elevation]!.unit}',
            label: climb.label,
          ),
      ...s.row([Metric.heartRate]),
    ];

// Leaf Fall

void paintLeafFall(SceneCanvas c, double t, SceneStats s) {
  // Trunks in three depths, light between them.
  c
    ..rect(0, 0, 360, 640, const Color(0xFFD9772B))
    ..circle(230, 230, 210, const Color(0xFFE58E3A))
    ..circle(230, 230, 130, const Color(0xFFF0A64C));
  for (final (color, n, w) in const [
    (Color(0xFFC0602A), 7, 18.0),
    (Color(0xFF94401F), 4, 30.0),
  ]) {
    for (var i = 0; i < n; i++) {
      final x = (i + 0.2 + 0.6 * noise(i + n)) * 360 / n;
      c.group(
        () => c
          ..rect(-w / 2, -20, w, 560, color)
          ..path(
            'M0 190L54 120L58 124L6 206Z M0 120L-46 58L-50 62L-4 138Z',
            color,
          ),
        x: x,
        turn: (noise(i + 9) - 0.5) * 5,
      );
    }
  }
  c
    ..path('M0 500Q100 462 210 492T360 476V640H0Z', const Color(0xFF7A331C))
    ..path(
      'M150 490Q128 530 176 556Q220 580 150 640H300 '
      'Q300 586 226 552Q178 528 182 488Z',
      const Color(0xFFB5652F),
    )
    ..path(
      'M0 580Q60 552 140 590T300 596L360 570V640H0Z',
      const Color(0xFF54200F),
    );

  c.faded(span(t, 1.1, 1.3), () {
    caption(c, 120, s.l10n.sceneDistance(s.unit));
    figure(c, 260, 178, s.distanceAt(easeOut(span(t, 1.6, 3.9))));
  });
  c.faded(span(t, 3.6, 4.2), () => statRow(c, 308, _hikeRow(s)));

  // A carpet of leaves covers everything, then the wind takes it.
  for (var i = 0; i < 112; i++) {
    final col = i % 8;
    final row = i ~/ 8;
    final home = Offset(
      col * 52 - 4 + (noise(i) - 0.5) * 34,
      row * 50 - 6 + (noise(i + 200) - 0.5) * 34,
    );
    final off = span(
      t,
      1.15 + home.dx / 420 + noise(i + 300) * 0.35,
      2.5 + home.dx / 420 + noise(i + 300) * 0.35,
    );
    if (off >= 1) continue;
    final gone = off * off;
    final land = easeOut(span(t, -0.5 + noise(i + 400) * 0.6, 0.75));
    c.group(
      () => leaf(c, leafColors[(i * 7 + row) % 5], maple: i % 3 != 0),
      x: home.dx + gone * 520,
      y: home.dy - (1 - land) * 200 - math.sin(off * 3) * 110 + gone * 60,
      turn: i * 67 + off * 520 + (1 - land) * 160,
      scaleX: 1.25 + 0.25 * noise(i + 500),
      scaleY: (1.25 + 0.25 * noise(i + 500)) *
          (off > 0 ? 0.35 + 0.65 * math.cos(off * 11).abs() : 1),
    );
  }
  // The last few keep falling.
  for (var i = 0; i < 12; i++) {
    final q = (t / 6 * 2 + noise(i + 70)) % 1;
    c.group(
      () => leaf(c, leafColors[i % 5], maple: i.isEven),
      x: noise(i + 80) * 360 + math.sin(q * 8 + i) * 26,
      y: q * 720 - 40,
      turn: q * 320 + i * 60,
      scaleX: 0.5,
      scaleY: 0.5 * (0.4 + 0.6 * math.cos(q * 10 + i).abs()),
    );
  }
}

// Waterfall

void paintWaterfall(SceneCanvas c, double t, SceneStats s) {
  const rock = Color(0xFF1F4A4F);
  const deep = Color(0xFF143338);
  c
    ..rect(0, 0, 360, 640, rock)
    ..rect(36, 40, 288, 480, deep)
    ..path(
      'M0 0H70L54 70L74 150L50 240L70 330L46 420L60 520H0Z',
      const Color(0xFF2E6660),
    )
    ..path(
      'M360 0H292L306 84L286 170L310 262L290 350L312 440L300 520H360Z',
      const Color(0xFF2E6660),
    )
    ..path('M0 0H30L20 110L34 210L10 330L24 520H0Z', const Color(0xFF3F8070))
    ..path(
      'M360 0H332L340 130L326 240L346 370L336 520H360Z',
      const Color(0xFF3F8070),
    );
  for (var i = 0; i < 9; i++) {
    c.rect(
      80 + noise(i) * 160,
      90 + i * 46,
      40 + noise(i + 9) * 40,
      4,
      const Color(0xFF1B4146),
      r: 2,
    );
  }

  caption(c, 158, s.l10n.sceneDistance(s.unit));
  figure(c, 296, 172, s.distanceAt(easeOut(span(t, 0.8, 3.6))), maxWidth: 256);
  c.faded(
    span(t, 3.4, 4),
    () => statRow(c, 344, _hikeRow(s), spread: 86, size: 30),
  );

  // The curtain of water parts and stays open on both sides.
  final open = easeInOut(span(t, 1.1, 3.1));
  for (final side in const [-1.0, 1.0]) {
    const full = 156.0;
    final width = lerp(full, 18, open);
    c.canvas
      ..save()
      ..translate(180 + side * full, 0)
      ..scale(-side * width / full, 1);
    final edge = Path()
      ..moveTo(0, -10)
      ..lineTo(full, -10);
    for (var y = -10.0; y <= 540; y += 12) {
      edge.lineTo(
        full + math.sin(y / 34 - t / 6 * tau * 6) * lerp(1, 16, open),
        y,
      );
    }
    edge
      ..lineTo(0, 540)
      ..close();
    c
      ..shape(edge, const Color(0xE68FD6E0))
      ..canvas.clipPath(edge);
    for (var i = 0; i < 12; i++) {
      final x = 6 + i * 13.0;
      final len = 90 + 120 * noise(i + 5);
      for (var k = 0; k < 2; k++) {
        final y = ((noise(i) + k / 2 + t / 6 * (7 + i % 3)) % 1) * 800 - 200;
        c.rect(
          x,
          y,
          7,
          len,
          i.isEven ? const Color(0xF2FFFFFF) : const Color(0xCC5DB7CB),
          r: 3.5,
        );
      }
    }
    c.canvas.restore();
  }
  // Thin threads of water still cross in front.
  for (var i = 0; i < 7; i++) {
    final y = ((noise(i + 40) + t / 6 * 6) % 1) * 800 - 160;
    c.rect(
      74 + i * 34 + noise(i) * 14,
      y,
      2.4,
      70,
      const Color(0x8CE2FAFF),
      r: 1.2,
    );
  }

  // The rainbow, then the pool and its mist.
  final bow = span(t, 2.8, 4);
  if (bow > 0) {
    for (final (i, color) in const [
      Color(0xFFFF6B6B),
      Color(0xFFFFB45E),
      Color(0xFFFFE66D),
      Color(0xFF6FE0A0),
      Color(0xFF5DB7F5),
      Color(0xFFA98BF0),
    ].indexed) {
      c.canvas.drawArc(
        Rect.fromCircle(
          center: const Offset(180, 556),
          radius: 160.0 - i * 8,
        ),
        math.pi,
        math.pi * easeInOut(bow),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.4
          ..color = color.withValues(alpha: 0.72),
      );
    }
  }
  c
    ..rect(0, 520, 360, 120, const Color(0xFF2A93A6))
    ..rect(0, 566, 360, 74, const Color(0xFF1F7A90));
  for (var i = 0; i < 7; i++) {
    final q = (t / 6 * 4 + i / 7) % 1;
    c.canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(180, 548),
        width: 120 + q * 360,
        height: 14 + q * 100,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Color.fromRGBO(210, 245, 250, 0.6 * (1 - q)),
    );
  }
  for (var i = 0; i < 16; i++) {
    final a = t / 6 * tau * 2 + i * 1.7;
    c.circle(
      i * 24.0 + math.sin(a) * 8,
      522 + math.cos(a) * 6,
      20 + 10 * noise(i + 3),
      const Color(0xD9EAFBFD),
    );
  }
  // Jungle leaves close to the eye.
  for (final (x, y, turn, k) in const [
    (-14.0, 660.0, 18.0, 1.5),
    (-10.0, 640.0, 52.0, 1.3),
    (374.0, 660.0, -20.0, 1.5),
    (372.0, 636.0, -56.0, 1.25),
    (-20.0, 90.0, 118.0, 1.1),
    (380.0, 70.0, -124.0, 1.1),
  ]) {
    c.group(
      () => c
        ..path('M0 0Q-34 -50 0 -124Q34 -50 0 0Z', const Color(0xFF0C2A22))
        ..line('M0 -6V-108', const Color(0xFF1D4B3B), 3),
      x: x,
      y: y,
      turn: turn + math.sin(t / 6 * tau * 2 + x) * 3,
      scaleX: k,
    );
  }
}

// Northern Lights

void _aurora(
  SceneCanvas c,
  double t, {
  required double y,
  required double height,
  required double phase,
  required Color low,
  required Color high,
  required double strength,
}) {
  final a = t / 6 * tau;
  double foot(double x) =>
      y +
      math.sin(x / 70 + phase + a) * 30 +
      math.sin(x / 31 + phase * 2 - a) * 10;
  for (var x = -6.0; x < 366; x += 6) {
    final ray = 0.55 +
        0.3 * math.sin(x / 13 + phase + a * 2) +
        0.15 * math.sin(x / 5.3 - a * 3);
    final h = height * (0.6 + 0.5 * ray);
    final rect = Rect.fromLTRB(x, foot(x) - h, x + 6.4, foot(x));
    c.canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            low.withValues(alpha: 0),
            low.withValues(alpha: strength * ray),
            high.withValues(alpha: strength * ray * 0.5),
            high.withValues(alpha: 0),
          ],
          stops: const [0, 0.12, 0.55, 1],
        ).createShader(rect),
    );
  }
}

void paintNorthernLights(SceneCanvas c, double t, SceneStats s) {
  const green = Color(0xFF3DFFA8);
  const violet = Color(0xFF9A5BFF);
  final glow = easeInOut(span(t, 0, 2.4));
  c
    ..rect(0, 0, 360, 640, const Color(0xFF0A1638))
    ..rect(0, 260, 360, 380, const Color(0xFF10214A));
  for (var i = 0; i < 70; i++) {
    c.circle(
      noise(i) * 360,
      noise(i + 80) * 420,
      0.6 + noise(i + 160) * 1.2,
      Colors.white.withValues(
        alpha: 0.35 + 0.4 * math.sin(t / 6 * tau * 2 + i * 3).abs(),
      ),
    );
  }
  _aurora(
    c,
    t,
    y: 350,
    height: 300,
    phase: 0.4,
    low: green,
    high: violet,
    strength: 0.8 * glow,
  );
  caption(c, 112, s.l10n.sceneDistance(s.unit));
  figure(c, 252, 178, s.distanceAt(easeOut(span(t, 0.3, 3.2))));
  c.faded(span(t, 3, 3.6), () => statRow(c, 300, _hikeRow(s)));
  // One curtain hangs in front of the figures.
  _aurora(
    c,
    t,
    y: 268,
    height: 190,
    phase: 2.6,
    low: const Color(0xFF28E0C8),
    high: violet,
    strength: 0.36 * glow,
  );

  c
    ..path(
      'M0 450L60 388L96 416L150 352L206 420L250 380L310 430L360 396V520H0Z',
      const Color(0xFF1C3566),
    )
    ..path(
      'M150 352L132 374L146 370L154 382L164 370L174 380Z '
      'M60 388L44 405L60 401L72 406Z M250 380L234 395L250 393L264 398Z',
      const Color(0xFF8FD8D0),
    );
  for (var i = 0; i < 13; i++) {
    pine(
      c,
      i * 31 - 6,
      500,
      54 + 46 * noise(i + 21),
      const Color(0xFF0B1B3A),
    );
  }
  // Snow that takes the sky's colour.
  final tint = 0.5 + 0.5 * math.sin(t / 6 * tau * 2);
  c
    ..path(
      'M0 500Q90 470 190 490T360 478V640H0Z',
      const Color(0xFF6FA9B8),
    )
    ..path(
      'M0 500Q90 470 190 490T360 478V640H0Z',
      Color.fromRGBO(61, 255, 168, 0.1 + 0.12 * tint * glow),
    )
    ..path('M0 572Q120 536 240 560T360 552V640H0Z', const Color(0xFFB9DCE4));
  // The tent, lit from inside.
  final lamp = 0.86 + 0.14 * math.sin(t * 5) * math.sin(t * 3.1);
  c.group(x: 112, y: 566, () {
    c
      ..ellipse(0, 4, 120, 16, Color.fromRGBO(255, 190, 90, 0.4 * lamp))
      ..path('M-82 0L-6 -104L14 -104L86 0Z', const Color(0xFFC9541F))
      ..path('M-82 0L-6 -104L34 0Z', const Color(0xFFFFB347))
      ..path('M-52 0L-6 -84L18 0Z', Color.fromRGBO(255, 232, 160, lamp))
      ..path('M-22 0L-6 -62L2 0Z', const Color(0xFF8A3A14))
      ..line('M-6 -104L-96 6M14 -104L98 6', const Color(0xFF0B1B3A), 1.6)
      ..path('M34 0L86 0L14 -104L-6 -104Z', const Color(0x33200818));
  });
  // Boots' prints up to it.
  for (var i = 0; i < 6; i++) {
    c.ellipse(
      282 - i * 24,
      622 - i * 8 + (i.isEven ? 0 : 7),
      6,
      3.4,
      const Color(0xFF7FAFC0),
    );
  }
}

// Snowline

/// A bank of cloud from [y] down, [deep] thick, puffed on both edges.
void _mist(SceneCanvas c, double y, double drift, double k, double deep) {
  for (var i = 0; i < 9; i++) {
    for (final edge in [0.0, deep]) {
      c.circle(
        i * 52 - 30 + drift,
        y + edge + math.sin(i * 2.3 + edge) * 14 * k,
        (40 + 22 * noise(i + 11 + edge)) * k,
        const Color(0xFFF6FAFE),
      );
    }
  }
  c.rect(-20, y, 400, deep, const Color(0xFFF6FAFE));
}

void paintSnowline(SceneCanvas c, double t, SceneStats s) {
  // The eye climbs: woods sink away, cloud passes, the peak stands clear.
  final up = easeInOut(span(t, 0.1, 3.9));
  final sky = Color.lerp(
    const Color(0xFF8FB4CC),
    const Color(0xFF1E6FC2),
    up,
  )!;
  c
    ..rect(0, 0, 360, 640, sky)
    ..rect(0, 250, 360, 390, Color.lerp(sky, Colors.white, 0.16)!)
    ..rect(0, 380, 360, 260, Color.lerp(sky, Colors.white, 0.32)!)
    ..circle(
      318,
      lerp(-120, 46, up),
      44,
      const Color(0x55FFF3C2),
    )
    ..circle(318, lerp(-120, 46, up), 28, const Color(0xFFFFF3C2));

  // The peak comes into view.
  c.group(y: lerp(300, 0, up), () {
    c
      ..path(
        'M-30 640L56 470L96 500L150 420L214 480L262 438L390 640Z',
        const Color(0xFF6E9CC6),
      )
      ..path(
        'M-60 700L84 452L120 420L186 306L236 384L262 400L420 700Z',
        const Color(0xFFF4F8FC),
      )
      ..path(
        'M186 306L236 384L262 400L420 700H232L206 560L228 470L196 404Z',
        const Color(0xFFB4CDE6),
      )
      ..path(
        'M120 420L84 452L52 508L92 480L104 520L130 462L146 486L152 424Z',
        const Color(0xFF5F7D9C),
      )
      ..path(
        'M262 400L252 452L276 440L290 500L306 480L300 452Z',
        const Color(0xFF486686),
      )
      ..group(
        x: 186,
        y: 306,
        scaleX: easeOut(span(t, 3.9, 4.4)),
        () => c
          ..line('M0 0V-38', const Color(0xFF23394F), 3.4)
          ..path(
            'M2 -38Q12 -44 20 -38T38 -38V-20Q28 -14 20 -20T2 -20Z',
            const Color(0xFFE5484D),
          ),
      );
  });

  // Three depths of wood, sinking at their own speed.
  for (final (n, y, sink, h, color, snow) in const [
    (9, 520.0, 420.0, 150.0, Color(0xFF5C87A0), Color(0xFFD5E5EF)),
    (6, 620.0, 640.0, 250.0, Color(0xFF2F6270), Color(0xFFEAF3F8)),
    (4, 760.0, 980.0, 400.0, Color(0xFF173F4B), Color(0xFFFFFFFF)),
  ]) {
    final down = sink * up;
    if (y - h + down > 660) continue;
    for (var i = 0; i < n; i++) {
      pine(
        c,
        (i + 0.5) * 360 / n + (noise(i + n) - 0.5) * 30,
        y + down,
        h * (0.8 + 0.35 * noise(i + n * 3)),
        color,
        snow: snow,
      );
    }
    c.rect(0, y + down - 12, 360, 400, snow);
  }

  caption(c, 84, s.l10n.sceneClimbed(s.unit));
  figure(c, 204, 150, s.climbAt(up));
  c.faded(
    span(t, 3.8, 4.4),
    () => statRow(
      c,
      256,
      s.row([Metric.distance, Metric.time]),
      spread: 150,
    ),
  );

  // The cloud: over the figure on the way, then a sea of it below.
  final drift = t * 7 - 20;
  _mist(c, lerp(-200, 760, span(t, 0.9, 2.9)), drift, 1.1, 70);
  _mist(c, lerp(800, 590, easeOut(span(t, 2, 4))), -drift * 0.6, 1, 160);
  snowfall(
    c,
    t,
    count: 40,
    color: Colors.white.withValues(alpha: 0.9 * (1 - span(t, 2, 3.4))),
  );
}
