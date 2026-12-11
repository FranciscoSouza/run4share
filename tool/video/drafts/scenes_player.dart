import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';

// Drafts for approval (Dec 2026): gadgets and race fuel. No brands; the
// music player is run4share's own design, on purpose.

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
          figure(
            c,
            -58,
            98,
            s.distanceAt(p),
            x: -6,
            color: _ink,
            maxWidth: 176,
          );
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
