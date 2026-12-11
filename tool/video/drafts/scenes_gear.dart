import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

// Drafts for approval (Dec 2026): gadgets and race fuel. No brands; the
// music player is run4share's own design, on purpose.

const _row = [Metric.time, Metric.rate, Metric.heartRate];
const _ink = Color(0xFF14202B);

void _note(SceneCanvas c, double x, double y, double s, Color color) => c.group(
      () => c
        ..ellipse(-12, 16, 8, 6, color)
        ..ellipse(14, 10, 8, 6, color)
        ..line('M-5 15V-16L21 -22V9', color, 4.5)
        ..path('M-7 -18L23 -24V-14L-7 -8Z', color),
      x: x,
      y: y,
      scaleX: s,
    );

/// A pocket music player with a click wheel, 236 x 426 around (0, 0).
/// [screen] draws on the display (-100, -166, 194 x 176), under its title
/// bar. [turn] moves the thumb's glow around the wheel. Own colours, no
/// marks: like the classics, not a copy of one.
void player(
  SceneCanvas c, {
  double turn = 0,
  Color body = const Color(0xFFFF6B4A),
  Color bar = const Color(0xFF2E6FB7),
  VoidCallback? screen,
}) {
  const cream = Color(0xFFFFF8EA);
  const mark = Color(0xFF7A6A5C);
  c
    ..rect(-118, -208, 242, 426, const Color(0x40200A05), r: 30)
    ..rect(-124, -214, 242, 426, body, r: 30)
    ..rect(-94, -209, 182, 4, const Color(0x59FFFFFF), r: 2)
    // The display, its title bar with play and battery.
    ..rect(-110, -200, 214, 220, const Color(0xFF241A2B), r: 14)
    ..rect(-100, -190, 194, 200, const Color(0xFFEAF6F3), r: 6)
    ..rect(-100, -190, 194, 24, bar, r: 6)
    ..rect(-100, -176, 194, 10, bar)
    ..path('M-90 -184L-78 -178L-90 -172Z', Colors.white)
    ..rect(62, -184, 22, 12, Colors.white, r: 3)
    ..rect(84, -181, 3, 6, Colors.white, r: 1)
    ..rect(64, -182, 15, 8, const Color(0xFF39C2B0), r: 1.5);
  screen?.call();
  // The wheel: menu, back, forward, play and pause.
  c
    ..circle(-3, 121, 83, const Color(0x33200A05))
    ..circle(-3, 117, 83, cream)
    ..group(
      () {
        for (var i = 0; i < 7; i++) {
          c.group(
            () => c.circle(
              0,
              -56,
              12,
              Color.fromRGBO(255, 201, 60, 0.55 - i * 0.07),
            ),
            turn: -i * 9.0,
          );
        }
      },
      x: -3,
      y: 117,
      turn: turn,
    )
    ..rect(-14, 50, 22, 3.5, mark, r: 1.5)
    ..rect(-14, 57, 22, 3.5, mark, r: 1.5)
    ..rect(-14, 64, 22, 3.5, mark, r: 1.5)
    ..path('M-58 110L-68 117L-58 124Z M-68 110L-78 117L-68 124Z', mark)
    ..path('M52 110L62 117L52 124Z M62 110L72 117L62 124Z', mark)
    ..path('M-14 170L-3 177L-14 184Z', mark)
    ..rect(1, 170, 3.5, 14, mark)
    ..rect(7, 170, 3.5, 14, mark)
    ..circle(-3, 119, 32, const Color(0x33200A05))
    ..circle(-3, 117, 32, body);
}

// Now Playing: the workout as a song on a click-wheel player.
void paintNowPlaying(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFFFFC93C))
    ..circle(60, 560, 190, const Color(0xFFFFD764))
    ..circle(330, 70, 150, const Color(0xFFFFD764));
  final beat = math.pow(1 - (t * 2) % 1, 3).toDouble();
  for (var i = 0; i < 6; i++) {
    final p = (t / 6 * 2 + i / 6) % 1;
    final left = i.isEven;
    c.faded(
      math.sin(p * math.pi),
      () => _note(
        c,
        (left ? 34 : 326) + math.sin(p * tau + i) * 9,
        560 - p * 480,
        0.9 + noise(i) * 0.5,
        const Color(0xFFE0762A),
      ),
    );
  }
  // The lead, swaying.
  final sway = math.sin(t / 6 * tau * 2) * 14;
  c
    ..stroke(
      Path()
        ..moveTo(246, 120)
        ..quadraticBezierTo(250 + sway, 40, 170 + sway, 54)
        ..quadraticBezierTo(80 - sway, 66, 92, -10),
      const Color(0xFFFFF8EA),
      7,
    )
    ..rect(238, 88, 16, 34, const Color(0xFFFFF8EA), r: 5);
  c.group(
    () {
      final p = easeOut(span(t, 0.3, 3.2));
      player(
        c,
        // Whole turns, so the loop doesn't jump.
        turn: t / 6 * 360 * 2,
        screen: () {
          caption(c, -144, s.l10n.sceneDistance(s.unit), x: -3, color: _ink);
          figure(c, -58, 98, s.distanceAt(p),
              x: -6, color: _ink, maxWidth: 176);
          for (var i = 0; i < 17; i++) {
            final h = 4 +
                14 *
                    (0.5 +
                            0.5 *
                                math.sin(t * tau * (1 + i % 3) / 1.5 + i * 1.7))
                        .abs() *
                    (0.6 + beat * 0.4);
            c.rect(
              -86 + i * 10.0,
              -32 - h,
              6,
              h,
              const Color(0xFF39C2B0),
              r: 2,
            );
          }
          c
            ..rect(-86, -25, 166, 6, const Color(0xFFC3D8D6), r: 3)
            ..rect(-86, -25, 166 * p, 6, const Color(0xFF2E6FB7), r: 3)
            ..circle(-86 + 166 * p, -22, 6, const Color(0xFF2E6FB7))
            ..text(
              -86,
              2,
              17,
              timeAt(s.time, p),
              color: _ink,
              align: TextAlign.start,
            );
          final rest = s.row([Metric.rate, Metric.heartRate]);
          if (rest.isNotEmpty) {
            c.faded(
              span(t, 3, 3.5),
              () => c.text(
                80,
                2,
                17,
                rest.map((e) => e.value).join('  ·  '),
                color: _ink,
                align: TextAlign.end,
                maxWidth: 110,
              ),
            );
          }
        },
      );
    },
    x: 183,
    y: 330 - beat * 3,
    turn: math.sin(t / 6 * tau) * 1.6,
  );
}

// Loud: headphones around the workout time, thumping.
void paintLoud(SceneCanvas c, double t, SceneStats s) {
  final beat = math.pow(1 - (t * 2) % 1, 2.4).toDouble();
  const bg = Color(0xFF3B1E8F);
  c.rect(0, 0, 360, 640, bg);
  for (var i = 4; i >= 0; i--) {
    final p = (i + (t * 1) % 1) / 5;
    c.faded(
      1 - p,
      () => c.stroke(
        Path()
          ..addOval(
            Rect.fromCircle(
              center: const Offset(180, 296),
              radius: 120 + p * 260,
            ),
          ),
        const Color(0xFF6A3FE0),
        14,
      ),
    );
  }
  for (var i = 0; i < 12; i++) {
    final h = 30 +
        96 *
            (0.5 + 0.5 * math.sin(t * tau * (1 + i % 2) + i * 2.1)) *
            (0.55 + beat * 0.45);
    for (var y = 0; y * 13 < h; y++) {
      c.rect(
        14 + i * 28.0,
        640 - 13.0 * (y + 1),
        22,
        10,
        Color.lerp(
          const Color(0xFFFF5D8F),
          const Color(0xFFFFC145),
          math.min<double>(1, y / 9),
        )!,
        r: 2,
      );
    }
  }
  final k = 1 + beat * 0.025;
  c.group(
    () {
      c
        ..stroke(
          Path()
            ..moveTo(-134, 20)
            ..quadraticBezierTo(-134, -176, 0, -176)
            ..quadraticBezierTo(134, -176, 134, 20),
          const Color(0xFFFFF3E2),
          26,
        )
        ..stroke(
          Path()
            ..moveTo(-108, -96)
            ..quadraticBezierTo(-84, -157, 0, -158)
            ..quadraticBezierTo(84, -157, 108, -96),
          const Color(0xFFFF5D8F),
          13,
        );
      for (final side in const [-1.0, 1.0]) {
        c.group(
          () => c
            ..rect(-14, -70, 46, 140, const Color(0xFF22104F), r: 22)
            ..rect(-34, -62, 46, 124, const Color(0xFFFF5D8F), r: 22)
            ..rect(-42, -44, 22, 88, const Color(0xFFFFF3E2), r: 11)
            ..rect(-28, -40, 6, 60, const Color(0x55FFFFFF), r: 3),
          x: side * (134 + beat * 3),
          y: 58,
          scaleX: side,
          scaleY: 1,
        );
      }
    },
    x: 180,
    y: 260,
    scaleX: k,
  );
  caption(c, 246, s.l10n.sceneWorkoutTime, maxWidth: 190);
  c.group(
    () => figure(
      c,
      0,
      104,
      timeAt(s.time, easeOut(span(t, 0.2, 2.6))),
      x: -3,
      maxWidth: 172,
    ),
    x: 180,
    y: 338,
    scaleX: k,
  );
  c.faded(
    span(t, 2.8, 3.3),
    () => statRow(
      c,
      454,
      [
        if (s.calories > 0)
          (value: s.caloriesAt(easeOut(span(t, 2.8, 3.8))), label: 'KCAL'),
        ...s.row([Metric.heartRate]),
      ],
      size: 48,
      label: 13,
      spread: 130,
    ),
  );
}

/// A running cap from its right side; the head's opening is on y 0, about
/// 190 wide without the peak.
void cap(
  SceneCanvas c, {
  Color main = const Color(0xFFFF5A36),
  Color side = const Color(0xFFD93F22),
  double peak = 0,
}) {
  c
    ..group(
      () => c
        ..path('M-8 -18Q70 -30 112 4Q116 14 100 12Q48 0 -8 8Z', side)
        ..line('M4 -8Q66 -16 104 6', const Color(0x66FFFFFF), 2),
      x: 78,
      turn: peak,
    )
    ..path('M-96 2Q-104 -92 -4 -98Q92 -96 98 -8Q98 4 88 6Q0 -10 -84 8Z', main)
    ..path('M-96 2Q-104 -92 -4 -98Q-50 -70 -48 0Q-70 2 -84 8Z', side)
    ..path('M-40 -50Q0 -66 44 -52L42 -24Q0 -36 -38 -24Z', Colors.white)
    ..line('M-4 -98Q44 -70 54 -2', const Color(0x55FFFFFF), 2)
    ..ellipse(-4, -99, 11, 6, side);
  for (var i = 0; i < 4; i++) {
    c.circle(-78 + i * 8.0, -34 + (i.isEven ? 0 : 9), 2.6, main);
  }
}

// Cap On: a cap drops onto the number; the number wears it.
void paintCapOn(SceneCanvas c, double t, SceneStats s) {
  c.rect(0, 0, 360, 640, const Color(0xFF1C8FE3));
  c.group(
    () {
      for (var i = 0; i < 12; i++) {
        c.group(
          () => c.path('M0 0L-62 -520H62Z', const Color(0xFF3CA6F0)),
          turn: i * 30,
        );
      }
    },
    x: 180,
    y: 330,
    turn: t * 5,
  );
  const lands = 1.5;
  final down = t < lands ? math.pow(span(t, 0.6, lands), 2).toDouble() : 1.0;
  final after = math.max<double>(0, t - lands);
  final bounce =
      after <= 0 ? 0.0 : math.exp(-after * 4.2) * math.cos(after * 17);
  final squash = after > 0 ? bounce * 0.13 : 0.0;
  c
    ..ellipse(180, 452, 136 + squash * 80, 11, const Color(0x33062A4A))
    ..group(
      () => figure(
        c,
        0,
        150,
        s.distanceAt(easeOut(span(t, 0, lands - 0.1))),
        x: 176,
        maxWidth: 312,
      ),
      y: 440,
      scaleX: 1,
      scaleY: 1 - squash,
    );
  c.group(
    () => cap(c, peak: bounce * 10 + math.sin(t * 5) * (t > 3 ? 2 : 0)),
    x: 112 + (1 - down) * 40,
    y: lerp(-60, 344, down) + squash * 96,
    turn: lerp(38, -9, down) + bounce * 5,
    scaleX: 0.92,
  );
  // Sweat drops fly off on the landing.
  if (after > 0 && after < 0.8) {
    for (var i = 0; i < 9; i++) {
      final a = -math.pi * (0.08 + i / 9 * 0.84);
      final d = 60 + easeOut(after / 0.8) * 130;
      c.faded(
        1 - after / 0.8,
        () => c.circle(
          150 + math.cos(a) * d,
          330 + math.sin(a) * d + after * after * 110,
          5 - noise(i) * 2,
          Colors.white,
        ),
      );
    }
  }
  c.faded(
    span(t, 1.7, 2.1),
    () => caption(c, 494, s.l10n.sceneDistance(s.unit)),
  );
  c.faded(span(t, 2.1, 2.7), () => statRow(c, 556, s.row(_row), size: 38));
}

/// A torn-open energy gel, 92 x 190 around (0, 0), its mouth at the top.
void gel(
  SceneCanvas c, {
  Color main = const Color(0xFFFF7A1A),
  Color side = const Color(0xFFE0560A),
  double squeeze = 0,
  bool open = true,
}) {
  final w = 46 - squeeze * 9;
  c
    ..shape(
      Path()
        ..moveTo(-38, -66)
        ..quadraticBezierTo(-w - 4, 0, -42, 78)
        ..lineTo(42, 78)
        ..quadraticBezierTo(w + 4, 0, 38, -66)
        ..close(),
      main,
    )
    ..shape(
      Path()
        ..moveTo(12, -66)
        ..quadraticBezierTo(w - 16, 0, 16, 78)
        ..lineTo(42, 78)
        ..quadraticBezierTo(w + 4, 0, 38, -66)
        ..close(),
      side,
    )
    ..rect(-45, 76, 90, 18, const Color(0xFFF3EFE6), r: 3);
  for (var i = 0; i < 9; i++) {
    c.rect(-39 + i * 9.4, 79, 2.4, 12, const Color(0xFFCFC8B8));
  }
  if (open) {
    c.path(
        'M-38 -64L-15 -78L-13 -98H13L15 -78L38 -64Z', const Color(0xFFF3EFE6));
  } else {
    c
      ..rect(-41, -82, 82, 18, const Color(0xFFF3EFE6), r: 3)
      ..path('M41 -80l10 -5l-10 -5Z', const Color(0xFFF3EFE6));
  }
  // A lightning bolt for a label.
  c
    ..circle(0, 4, 27, const Color(0xFFFFF3D6))
    ..path('M6 -16L-13 8H-1L-6 25L14 0H2Z', side);
}

// Gel Boost: an energy gel fills the number.
void paintGelBoost(SceneCanvas c, double t, SceneStats s) {
  const glow = Color(0xFFFF8A24);
  c
    ..rect(0, 0, 360, 640, const Color(0xFF0E4A43))
    ..circle(180, 372, 240, const Color(0xFF125950))
    ..circle(180, 372, 168, const Color(0xFF176A5F));
  final pour = easeOut(span(t, 0.7, 1)) * (1 - span(t, 3.3, 3.6));
  final level = easeInOut(span(t, 0.9, 3.5));
  const base = 434.0;
  const size = 164.0;
  const top = base - size * 0.72;
  final text = s.distanceAt(1);
  // The stream, behind the number.
  if (pour > 0) {
    final wob = math.sin(t * 13) * 2;
    c.stroke(
      Path()
        ..moveTo(168, 186)
        ..quadraticBezierTo(162 + wob, 240, 164, base - 8),
      glow,
      15 * pour,
    );
  }
  figure(c, base, size, text, color: const Color(0xFF07332E), maxWidth: 326);
  final y = lerp(base + 6, top - 10, level);
  final wave = Path()..moveTo(-10, 660);
  for (var x = -10.0; x <= 370; x += 10) {
    wave.lineTo(
      x,
      y + math.sin(x / 34 + t * 5) * 5 * (1 - span(t, 4, 5.2) * 0.6),
    );
  }
  wave
    ..lineTo(370, 660)
    ..close();
  c.canvas
    ..save()
    ..clipPath(wave);
  c.canvas.saveLayer(null, Paint());
  figure(c, base, size, text, color: glow, maxWidth: 326);
  // Bubbles up the filled part, only where there's gel.
  for (var i = 0; i < 10; i++) {
    final p = (t / 3 + noise(i)) % 1;
    final by = lerp(base - 6, y, p);
    if (by < y + 8 || level < 0.1) continue;
    c.canvas.drawCircle(
      Offset(44 + noise(i + 5) * 272, by),
      3 + noise(i + 2) * 4,
      Paint()
        ..color = const Color(0xAAFFC988)
        ..blendMode = BlendMode.srcATop,
    );
  }
  c.canvas
    ..restore()
    ..restore();
  final tip = easeInOut(span(t, 0.2, 0.8)) * (1 - easeInOut(span(t, 3.5, 4.1)));
  c.group(
    () => gel(c, squeeze: pour * (0.7 + 0.3 * math.sin(t * 9))),
    x: lerp(180, 232, tip),
    y: lerp(150, 122, tip) + math.sin(t / 6 * tau * 2) * 4,
    turn: tip * -134,
  );
  c.faded(
    span(t, 0.2, 0.7),
    () => caption(c, 474, s.l10n.sceneRidden(s.unit)),
  );
  c.faded(span(t, 3.6, 4.1), () => statRow(c, 540, s.row(_row), size: 40));
}
