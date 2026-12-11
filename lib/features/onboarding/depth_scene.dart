import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';

/// The introduction's Depth page: not a template, nobody can pick it.
const depthScene = VideoTemplate(
  id: 'welcome-depth',
  name: 'Depth',
  sport: SportKind.ride,
  paint: paintStepBehind,
);

/// The number starts flat on the picture,
/// then goes behind the bike (approved 10 Dec 2026). 6 seconds, looped.
void paintStepBehind(SceneCanvas c, double t, SceneStats s) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF24366F))
    ..rect(0, 130, 360, 510, const Color(0xFF6A4A93))
    ..rect(0, 250, 360, 390, const Color(0xFFD9607F))
    ..rect(0, 350, 360, 290, const Color(0xFFF79A63))
    ..circle(110, 430, 92, const Color(0xFFFFC46B))
    ..circle(110, 430, 68, const Color(0xFFFFE0A0))
    ..path(
      'M0 470Q70 410 150 452Q240 400 360 446V560H0Z',
      const Color(0xFF8A4A7F),
    )
    ..path(
      'M0 512Q90 470 190 506Q280 478 360 500V580H0Z',
      const Color(0xFF5C326B),
    )
    ..rect(0, 556, 360, 84, const Color(0xFF2B2140))
    ..rect(0, 552, 360, 5, const Color(0xFFF79A63));
  for (var x = 14.0; x < 360; x += 90) {
    c.rect(x, 604, 46, 4, const Color(0x55FFFFFF));
  }

  // 0 in front, 1 behind; it pops a little as it changes place.
  final back = easeOut(span(t, 1.9, 2.5)) * (1 - easeOut(span(t, 5.5, 5.9)));
  final pop = math.sin(span(t, 1.9, 2.6) * math.pi) * 0.05;
  void number() => c.group(
        () {
          caption(c, -176, s.l10n.sceneRidden(s.unit), x: 0);
          figure(c, 0, 196, s.distanceAt(1, decimals: 1), x: 0, maxWidth: 340);
        },
        x: 180,
        y: 366,
        scaleX: 1 + pop,
      );
  number();

  const paint = Color(0xFF17B3A6);
  const dark = Color(0xFF1C2230);
  c.ellipse(214, 572, 112, 7, const Color(0x66000000));
  wheel(
    c,
    214,
    452,
    112,
    20,
    spokes: 18,
    tyre: 12,
    tyreColor: dark,
    spokeColor: const Color(0xFFE8EEF2),
    rim: const Color(0xFFB9C4CC),
  );
  c
    ..line('M-20 318L132 304', paint, 13)
    ..line('M-20 500L140 332', paint, 15)
    ..line('M130 282L146 340', paint, 17)
    ..line('M146 340Q162 402 214 452', const Color(0xFF0E7F78), 10)
    ..circle(214, 452, 10, dark)
    ..line('M130 282L126 266L166 258', dark, 9)
    ..line('M166 258Q206 258 204 292Q198 318 168 316', dark, 11)
    ..line(
      'M191 266Q208 273 204 294Q198 318 168 316',
      const Color(0xFFFF5A36),
      11,
    );
  if (back < 1) c.faded(1 - back, number);
}
