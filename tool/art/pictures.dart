import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scenes_gear.dart';
import 'package:run4share/features/video/scenes_pets.dart';
import 'package:run4share/features/video/scenes_pilates.dart';

import '../video/drafts/scenes_player.dart';

// The pet and gear template pictures (Dec 2026), 360 x 640 units, turned
// into assets/templates/*.jpg by make_pictures_test.dart. Mixtape waits for
// Francisco's yes.

typedef Picture = ({
  StoryTemplate template,
  void Function(SceneCanvas c) paint
});

const _none = <Color>[Colors.black, Colors.black];

/// A running shoe from its right side, about 120 wide, its sole on y 0.
void shoe(SceneCanvas c, Color main, Color dark, {Color sole = Colors.white}) {
  c
    ..path('M-58 -14Q-60 -2 -50 0H54Q66 -2 62 -14Q0 -22 -58 -14Z', sole)
    ..path(
      'M-56 -14Q-62 -40 -52 -60Q-36 -50 -22 -62L4 -42Q26 -30 50 -28Q64 -24 62 -13Q0 -20 -56 -14Z',
      main,
    )
    ..path('M-56 -14Q-60 -36 -53 -56Q-42 -50 -36 -48Q-40 -28 -30 -16Z', dark)
    ..path('M34 -30Q60 -30 62 -13Q50 -15 38 -16Q44 -24 34 -30Z', dark)
    ..line('M-16 -50L-4 -58M-8 -43L4 -51M1 -37L12 -44', Colors.white, 3.4)
    ..circle(-14, -27, 4, Colors.white)
    ..circle(0, -25, 4, Colors.white)
    ..circle(14, -23, 4, Colors.white);
}

void _pawPrint(SceneCanvas c, double x, double y, double turn, Color color) =>
    c.group(
      () => c
        ..path('M0 -4Q16 -2 15 12Q12 22 0 17Q-12 22 -15 12Q-16 -2 0 -4Z', color)
        ..ellipse(-17, -7, 5.5, 8, color)
        ..ellipse(-7, -17, 5.5, 8.5, color)
        ..ellipse(7, -17, 5.5, 8.5, color)
        ..ellipse(17, -7, 5.5, 8, color),
      x: x,
      y: y,
      turn: turn,
    );

void _solePrint(SceneCanvas c, double x, double y, double turn, Color color) =>
    c.group(
      () {
        c.path(
          'M0 -38Q18 -36 17 -12Q16 2 12 12H-12Q-17 0 -17 -14Q-16 -36 0 -38Z '
          'M-11 18H11Q14 38 0 40Q-14 38 -11 18Z',
          color,
        );
        for (var i = 0; i < 4; i++) {
          c.rect(-13, -27.0 + i * 10, 26, 3, const Color(0xFF6B4530));
        }
      },
      x: x,
      y: y,
      turn: turn,
    );

void _goodBoy(SceneCanvas c) => goodDog(c);

/// [behind] is drawn between the sky and the dog (onboarding's Depth page).
void goodDog(SceneCanvas c, {VoidCallback? behind}) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF6C4E9E))
    ..rect(0, 120, 360, 520, const Color(0xFF9A5AA3))
    ..rect(0, 230, 360, 410, const Color(0xFFDB6C8F))
    ..rect(0, 330, 360, 310, const Color(0xFFF59A7B))
    ..circle(196, 380, 118, const Color(0xFFFFC27A))
    ..circle(196, 380, 88, const Color(0xFFFFE0A0));
  behind?.call();
  c
    ..path('M0 440Q90 390 180 430T360 410V640H0Z', const Color(0xFF8B4A7E))
    ..path('M0 520Q170 440 360 506V640H0Z', const Color(0xFF4A2A5C));
  for (var i = 0; i < 26; i++) {
    final x = i * 14.5;
    final y = 520 - 46 * math.sin((x / 360) * math.pi) + noise(i) * 4;
    c.path(
      'M${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)}l4 -${(12 + noise(i + 3) * 10).toStringAsFixed(1)}l5 16Z',
      const Color(0xFF4A2A5C),
    );
  }
  c
    ..stroke(
      Path()
        ..moveTo(206, 372)
        ..quadraticBezierTo(90, 420, -10, 350),
      const Color(0xFFD93A3A),
      6,
    )
    ..group(() => dog(c, wag: 14, bounce: 4), x: 160, y: 486, scaleX: 1.12);
  for (final (x, y, r) in const [
    (40.0, 584.0, 5.0),
    (110.0, 606.0, 4.0),
    (250.0, 580.0, 5.0),
    (318.0, 604.0, 4.0),
  ]) {
    for (var i = 0; i < 5; i++) {
      c.circle(
        x + math.cos(i * tau / 5) * r * 1.4,
        y + math.sin(i * tau / 5) * r * 1.4,
        r,
        const Color(0xFFF59A7B),
      );
    }
    c.circle(x, y, r * 0.8, const Color(0xFFFFE0A0));
  }
}

void _catNap(SceneCanvas c) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF30407A))
    ..rect(44, 214, 272, 286, const Color(0xFF4A5C9E), r: 10)
    ..rect(58, 228, 244, 262, const Color(0xFF141C42), r: 4)
    ..circle(236, 296, 34, const Color(0xFFFFF0C9))
    ..circle(250, 288, 30, const Color(0xFF141C42));
  for (var i = 0; i < 26; i++) {
    c.circle(
      66 + noise(i) * 228,
      236 + noise(i + 30) * 150,
      1 + noise(i + 60) * 1.4,
      const Color(0xFFFFF0C9),
    );
  }
  c
    ..path(
      'M58 440L96 414L128 434L166 400L214 438L250 416L302 446V490H58Z',
      const Color(0xFF26336B),
    )
    ..rect(176, 228, 8, 262, const Color(0xFF4A5C9E))
    ..rect(20, 494, 320, 22, const Color(0xFFF2C48D), r: 4)
    ..rect(20, 510, 320, 8, const Color(0xFFC98F55), r: 3)
    // Shoes drying on the sill.
    ..group(
      () => shoe(c, const Color(0xFF39C2B0), const Color(0xFF238A80)),
      x: 276,
      y: 494,
      scaleX: 0.82,
    );
  const fur = Color(0xFFF08A3C);
  const dark = Color(0xFFC5601F);
  const cream = Color(0xFFFFE9C9);
  c
    ..rect(30, 478, 190, 18, const Color(0xFFD94A6A), r: 9)
    ..path(
      'M44 480Q36 408 120 402Q206 400 208 480Z',
      fur,
    )
    ..line(
      'M124 404Q130 422 124 438M148 406Q156 424 151 442M172 416Q180 430 177 446',
      dark,
      7,
    )
    ..line('M204 474Q170 490 104 478', dark, 17)
    ..line('M118 480L102 477', cream, 15)
    ..path('M46 432L42 394L70 414Z M98 418L118 392L118 432Z', fur)
    ..path(
      'M51 424L49 405L63 415Z M103 417L113 403L113 424Z',
      const Color(0xFFFF9FA8),
    )
    ..ellipse(82, 446, 44, 34, fur)
    ..path('M74 414L78 426L83 413L88 426L92 414Q83 408 74 414Z', dark)
    ..path('M62 460Q82 448 102 460Q98 478 82 478Q66 478 62 460Z', cream)
    ..path('M77 455H87L82 461Z', const Color(0xFFD94A6A))
    ..line(
      'M56 444Q64 452 72 444M92 444Q100 452 108 444',
      const Color(0xFF5A2A12),
      3,
    )
    ..line('M58 460L34 458M58 466L36 470', const Color(0x99FFFFFF), 1.6);
  for (final (x, y, k) in const [
    (136.0, 372.0, 1.0),
    (152.0, 346.0, 0.75),
    (163.0, 326.0, 0.5),
  ]) {
    c.group(
      () => c.line('M-9 -10H9L-9 10H9', const Color(0xFFFFF0C9), 4),
      x: x,
      y: y,
      scaleX: k,
    );
  }
  c
    ..rect(0, 566, 360, 74, const Color(0xFF212D5C))
    ..rect(0, 566, 360, 6, const Color(0xFF4A5C9E));
}

void _hiddenLion(SceneCanvas c) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF0F5B4F))
    ..circle(180, 400, 260, const Color(0xFF14705F))
    ..circle(180, 400, 190, const Color(0xFF1A8570));
  void leaf(double x, double y, double turn, double k, Color a, Color b) =>
      c.group(
        () => c
          ..path('M0 0Q-46 -70 0 -190Q46 -70 0 0Z', a)
          ..path('M0 0Q46 -70 0 -190Z', b),
        x: x,
        y: y,
        turn: turn,
        scaleX: k,
      );
  for (var i = 0; i < 7; i++) {
    leaf(
      -10 + i * 62.0,
      470,
      -34 + i * 11.0,
      0.95,
      const Color(0xFF0F6B55),
      const Color(0xFF0C5A49),
    );
  }
  c.group(() => lion(c), x: 180, y: 452, scaleX: 0.98);
  for (final (x, turn, k, i) in const [
    (-14.0, 34.0, 1.35, 0),
    (374.0, -34.0, 1.35, 1),
    (26.0, 10.0, 1.1, 1),
    (334.0, -10.0, 1.1, 0),
    (76.0, 24.0, 0.85, 0),
    (284.0, -24.0, 0.85, 1),
    (130.0, -8.0, 0.62, 1),
    (232.0, 8.0, 0.62, 0),
    (180.0, 2.0, 0.5, 0),
  ]) {
    leaf(
      x,
      652,
      turn,
      k,
      i == 0 ? const Color(0xFF39A96B) : const Color(0xFF2B8F5C),
      i == 0 ? const Color(0xFF2E9460) : const Color(0xFF237A50),
    );
  }
}

void _muddyPaws(SceneCanvas c) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF4F7A3A))
    ..path(
      'M74 660Q40 480 96 330T84 -20H292Q330 120 288 300T306 660Z',
      const Color(0xFF8A5C3E),
    )
    ..path(
      'M92 660Q60 480 114 330T104 -20H274Q310 120 270 300T288 660Z',
      const Color(0xFFA06E4B),
    );
  for (var i = 0; i < 26; i++) {
    final right = i.isEven;
    final x = right ? 306 + noise(i) * 50 : noise(i) * 58;
    final y = noise(i + 20) * 640;
    c.group(
      () => c.path(
        'M0 0Q-9 -14 0 -30Q9 -14 0 0Z M2 0Q10 -14 26 -18Q16 0 2 0Z',
        i % 3 == 0 ? const Color(0xFF74A552) : const Color(0xFF5F9246),
      ),
      x: x,
      y: y,
      turn: noise(i + 7) * 360,
    );
  }
  const mud = Color(0xFF5C3A27);
  for (final (x, y) in const [
    (150.0, 596.0),
    (118.0, 508.0),
    (158.0, 420.0),
    (134.0, 332.0),
    (172.0, 246.0),
  ]) {
    _solePrint(c, x, y, x > 145 ? 8 : -2, mud);
  }
  for (final (x, y, turn) in const [
    (232.0, 612.0, -8.0),
    (262.0, 566.0, 6.0),
    (224.0, 516.0, -10.0),
    (254.0, 468.0, 4.0),
    (222.0, 418.0, -6.0),
    (250.0, 368.0, 8.0),
    (226.0, 320.0, 0.0),
    (256.0, 274.0, 12.0),
    (236.0, 228.0, 10.0),
  ]) {
    _pawPrint(c, x, y, turn, mud);
  }
}

void _mixtape(SceneCanvas c) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFFE8486F))
    ..path('M0 260L360 160V640H0Z', const Color(0xFFF0607F))
    ..path('M0 470L360 370V640H0Z', const Color(0xFFF77C92));
  void lead(Color color, double w, double dy) => c.stroke(
        Path()
          ..moveTo(232, 252 + dy)
          ..quadraticBezierTo(250, 190 + dy, 300, 214 + dy)
          ..quadraticBezierTo(352, 246 + dy, 322, 320 + dy)
          ..quadraticBezierTo(296, 392 + dy, 330, 452 + dy)
          ..moveTo(300, 214 + dy)
          ..quadraticBezierTo(372, 200 + dy, 338, 520 + dy),
        color,
        w,
      );
  lead(const Color(0x33520A20), 6, 6);
  lead(const Color(0xFFFFF8EA), 5, 0);
  for (final (x, y, turn) in const [
    (328.0, 462.0, 20.0),
    (336.0, 530.0, -14.0),
  ]) {
    c.group(
      () => c
        ..rect(-5, -12, 10, 26, const Color(0xFFFFF8EA), r: 5)
        ..circle(-4, 14, 13, const Color(0xFFFFF8EA))
        ..circle(-9, 16, 8, const Color(0xFF39C2B0)),
      x: x,
      y: y,
      turn: turn,
    );
  }
  c.group(
    () {
      player(
        c,
        body: const Color(0xFF2FB7AA),
        bar: const Color(0xFF4A2C7A),
        turn: 40,
        screen: () => _song(c),
      );
    },
    x: 152,
    y: 438,
    turn: -11,
    scaleX: 0.84,
  );
}

/// The favourite song on the player's display.
void _song(SceneCanvas c) {
  c
    ..rect(-84, -150, 78, 78, const Color(0xFFE8486F), r: 8)
    ..group(
      () => c.path(
        'M0 14Q-20 0 -15 -12Q-9 -20 0 -10Q9 -20 15 -12Q20 0 0 14Z',
        Colors.white,
      ),
      x: -45,
      y: -109,
      scaleX: 1.5,
    )
    ..rect(8, -142, 70, 9, const Color(0xFF241A2B), r: 4.5)
    ..rect(8, -122, 52, 7, const Color(0xFF8FA6A8), r: 3.5)
    ..rect(8, -104, 60, 7, const Color(0xFF8FA6A8), r: 3.5);
  for (var i = 0; i < 12; i++) {
    final h = 8 + 34 * noise(i * 3 + 1);
    c.rect(-84 + i * 14.0, -20 - h, 9, h, const Color(0xFF39C2B0), r: 2);
  }
  c
    ..rect(-84, -8, 163, 6, const Color(0xFFC3D8D6), r: 3)
    ..rect(-84, -8, 104, 6, const Color(0xFF4A2C7A), r: 3)
    ..circle(20, -5, 6, const Color(0xFF4A2C7A));
}

void _raceKit(SceneCanvas c) {
  c.rect(0, 0, 360, 640, const Color(0xFF12828C));
  for (var i = -8; i < 16; i++) {
    c.path(
      'M${i * 48} 640L${i * 48 + 320} 0h22L${i * 48 + 22} 640Z',
      const Color(0xFF17919B),
    );
  }
  c
    ..ellipse(112, 402, 96, 10, const Color(0x33042A30))
    ..group(() => cap(c), x: 104, y: 396, turn: -8, scaleX: 0.86);
  for (final (i, (x, y, turn)) in const [
    (262.0, 372.0, 12.0),
    (312.0, 388.0, 20.0),
  ].indexed) {
    c
      ..group(
        () => c.rect(-40, -80, 84, 180, const Color(0x33042A30), r: 8),
        x: x + 5,
        y: y + 6,
        turn: turn,
        scaleX: 0.62,
      )
      ..group(
        () => gel(
          c,
          open: false,
          main: i == 0 ? const Color(0xFFFFC93C) : const Color(0xFFE8486F),
          side: i == 0 ? const Color(0xFFE09A12) : const Color(0xFFB72A50),
        ),
        x: x,
        y: y,
        turn: turn,
        scaleX: 0.62,
      );
  }
  // Watch.
  c.group(
    () => c
      ..rect(-15, -78, 34, 160, const Color(0x33042A30), r: 10)
      ..rect(-18, -82, 34, 160, const Color(0xFF14202B), r: 10)
      ..circle(-1, 0, 34, const Color(0xFF2E3F4E))
      ..circle(-1, 0, 28, const Color(0xFF0B1218))
      ..stroke(
        Path()
          ..addArc(
            Rect.fromCircle(center: const Offset(-1, 0), radius: 22),
            -math.pi / 2,
            4.4,
          ),
        const Color(0xFFB9F56A),
        5,
      )
      ..rect(-10, -4, 18, 3.4, Colors.white, r: 1.5)
      ..rect(-7, 4, 12, 3.4, const Color(0xFF39C2B0), r: 1.5)
      ..rect(32, -7, 6, 14, const Color(0xFF2E3F4E), r: 2),
    x: 296,
    y: 534,
    turn: 14,
  );
  c
    ..ellipse(96, 504, 72, 8, const Color(0x33042A30))
    ..group(
      () => shoe(c, const Color(0xFFFF6B4A), const Color(0xFFD1441F)),
      x: 96,
      y: 502,
      scaleX: 1.16,
    )
    ..ellipse(150, 592, 72, 8, const Color(0x33042A30))
    ..group(
      () => shoe(c, const Color(0xFFFF6B4A), const Color(0xFFD1441F)),
      x: 150,
      y: 590,
      scaleX: 1.16,
    );
}

void _gelWall(SceneCanvas c) {
  const pairs = [
    (Color(0xFFFFC93C), Color(0xFFE8486F), Color(0xFFB72A50)),
    (Color(0xFF39C2B0), Color(0xFFFF7A1A), Color(0xFFE0560A)),
    (Color(0xFFE8486F), Color(0xFF39C2B0), Color(0xFF1E8E83)),
    (Color(0xFF6A3FE0), Color(0xFFFFC93C), Color(0xFFE09A12)),
    (Color(0xFFFF7A1A), Color(0xFF6A3FE0), Color(0xFF4A25AE)),
  ];
  for (var y = 0; y < 4; y++) {
    for (var x = 0; x < 3; x++) {
      final (bg, a, b) = pairs[(x * 2 + y * 3) % 5];
      final cx = x * 120 + 60.0;
      final cy = y * 160 + 80.0;
      c
        ..rect(x * 120.0, y * 160.0, 121, 161, bg)
        ..group(
          () => c.path('M-30 66L90 190V80L30 -60Z', const Color(0x1F000000)),
          x: cx,
          y: cy,
        )
        ..group(
          () => gel(c, main: a, side: b, open: false),
          x: cx,
          y: cy,
          turn: (x + y).isEven ? 10 : -10,
          scaleX: 0.72,
        );
    }
  }
}

void _heavyMetal(SceneCanvas c) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFF21305F))
    ..circle(180, 420, 220, const Color(0xFF2A3C76))
    ..circle(180, 420, 160, const Color(0xFF344A90))
    ..rect(0, 546, 360, 94, const Color(0xFF151F42))
    ..rect(0, 546, 360, 6, const Color(0xFF4A63B8))
    ..ellipse(180, 570, 120, 12, const Color(0x55000000));
  const iron = Color(0xFF0E1426);
  // A kettlebell with a face, enjoying its music.
  c
    ..stroke(
      Path()
        ..moveTo(122, 416)
        ..quadraticBezierTo(112, 300, 180, 300)
        ..quadraticBezierTo(248, 300, 238, 416),
      iron,
      30,
    )
    ..circle(180, 468, 100, iron)
    ..rect(124, 550, 112, 20, iron, r: 8)
    ..circle(180, 468, 66, const Color(0xFFFFC93C))
    ..line('M148 458Q158 446 168 458M192 458Q202 446 212 458', iron, 6)
    ..path('M152 478H208Q204 508 180 508Q156 508 152 478Z', iron)
    ..path(
      'M166 500Q180 490 194 500Q188 508 180 508Q172 508 166 500Z',
      const Color(0xFFFF5D8F),
    );
  c.stroke(
    Path()
      ..moveTo(76, 452)
      ..quadraticBezierTo(70, 268, 180, 264)
      ..quadraticBezierTo(290, 268, 284, 452),
    const Color(0xFFFFF3E2),
    18,
  );
  for (final side in const [-1.0, 1.0]) {
    c.group(
      () => c
        ..rect(-12, -52, 40, 104, const Color(0xFFB72A50), r: 18)
        ..rect(-26, -46, 38, 92, const Color(0xFFFF5D8F), r: 18),
      x: 180 + side * 108,
      y: 468,
      scaleX: side,
      scaleY: 1,
    );
  }
  for (final (x, y, k) in const [
    (46.0, 320.0, 1.0),
    (312.0, 290.0, 1.25),
    (326.0, 366.0, 0.8),
  ]) {
    c.group(
      () => c
        ..ellipse(-12, 16, 8, 6, const Color(0xFFFFC93C))
        ..ellipse(14, 10, 8, 6, const Color(0xFFFFC93C))
        ..line('M-5 15V-16L21 -22V9', const Color(0xFFFFC93C), 4.5),
      x: x,
      y: y,
      scaleX: k,
    );
  }
}

// Pilates (approved 21 Dec 2026). The figures are the template's stickers.

void _reformerLight(SceneCanvas c) {
  reformerRoom(c);
  reformer(c, 118);
}

void _matAndRing(SceneCanvas c) {
  for (var i = 0; i < 8; i++) {
    c
      ..rect(
        i * 45.0,
        0,
        45,
        640,
        i.isOdd ? const Color(0xFFE0C6A2) : const Color(0xFFE7CFAD),
      )
      ..rect(i * 45.0, 0, 1.5, 640, const Color(0xFFCFB18A));
  }
  // The mat, a little askew.
  c
    ..group(x: 180, y: 400, turn: -9, () {
      c.rect(-78, -214, 156, 430, const Color(0xFF7FA392), r: 14);
      for (var i = 0; i < 12; i++) {
        c.rect(-70, -200.0 + i * 34, 140, 2, const Color(0xFF739886));
      }
      c.rect(-78, -214, 156, 30, const Color(0xFF6E9381), r: 14);
    })
    // The ring with its pads.
    ..group(x: 250, y: 300, () {
      c
        ..stroke(
          Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 44)),
          const Color(0xFF3E4F63),
          10,
        )
        ..rect(-14, -54, 28, 18, const Color(0xFFD9917F), r: 7)
        ..rect(-14, 36, 28, 18, const Color(0xFFD9917F), r: 7);
    })
    ..circle(118, 520, 30, const Color(0xFFF2C14E))
    ..circle(108, 510, 9, const Color(0xFFF8DB8E))
    // A folded towel.
    ..group(x: 291, y: 518, turn: 14, () {
      c
        ..rect(-39, -32, 78, 64, const Color(0xFFF7F2EA), r: 5)
        ..rect(-39, -20, 78, 5, const Color(0xFFD9917F))
        ..rect(-39, 16, 78, 5, const Color(0xFFD9917F));
    })
    ..circle(52, 244, 20, const Color(0xFF3E4F63))
    ..circle(52, 244, 12, const Color(0xFF5C7088));
}

void _theHundred(SceneCanvas c) => hundredDial(c);

void _propWall(SceneCanvas c) {
  c
    ..rect(0, 0, 360, 640, const Color(0xFFF4EBDF))
    ..rect(38, 344, 284, 164, const Color(0xFFB98A5E), r: 6);
  const balls = [
    Color(0xFF7FA392),
    Color(0xFFE58E7A),
    Color(0xFF7C9CC4),
    Color(0xFFF1C35A),
    Color(0xFFC9B6CC),
    Color(0xFFE58E7A),
  ];
  const groove = Color(0x1F000000);
  for (final (i, colour) in balls.indexed) {
    final x = 46.0 + (i % 3) * 92;
    final y = 352.0 + (i ~/ 3) * 74;
    c
      ..rect(x, y, 84, 66, const Color(0xFFE9D8C3))
      ..circle(x + 42, y + 36, 26, colour);
    for (final r in const [18.0, 9.0]) {
      c.stroke(
        Path()
          ..addOval(Rect.fromCircle(center: Offset(x + 42, y + 36), radius: r)),
        groove,
        2,
      );
    }
  }
  c
    ..rect(0, 508, 360, 132, const Color(0xFFC9A47D))
    ..rect(0, 506, 360, 5, const Color(0xFFAE8963))
    ..rect(40, 268, 280, 6, const Color(0xFF8A6A55), r: 3);
  // Two rings on pegs above the shelf.
  for (final x in const [90.0, 150.0]) {
    c
      ..rect(x - 2, 200, 4, 12, const Color(0xFF8A6A55))
      ..stroke(
        Path()..addOval(Rect.fromCircle(center: Offset(x, 236), radius: 26)),
        const Color(0xFF3E4F63),
        8,
      )
      ..rect(x - 9, 202, 18, 12, const Color(0xFFE58E7A), r: 5)
      ..rect(x - 9, 258, 18, 12, const Color(0xFFE58E7A), r: 5);
  }
  c
    ..circle(226, 250, 18, const Color(0xFFF1C35A))
    ..circle(262, 250, 18, const Color(0xFFE58E7A))
    ..circle(296, 252, 16, const Color(0xFF7C9CC4))
    ..stroke(
      parsePath(
        'M300 506Q290 470 300 440M300 506Q320 466 340 452 '
        'M300 506Q280 480 262 470',
      ),
      const Color(0xFF5E8A6C),
      7,
    )
    ..rect(288, 486, 26, 22, const Color(0xFFC9775A), r: 4);
}

const List<Picture> draftPictures = [
  (
    template: StoryTemplate(
      id: 'good-dog',
      name: 'Good Dog',
      themeId: 'big-distance',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.walk,
      position: Offset(0.5, 0.19),
    ),
    paint: _goodBoy,
  ),
  (
    template: StoryTemplate(
      id: 'cat-nap',
      name: 'Cat Nap',
      themeId: 'day-ticket',
      format: ShareFormat.story,
      colours: _none,
      position: Offset(0.5, 0.16),
    ),
    paint: _catNap,
  ),
  (
    template: StoryTemplate(
      id: 'hidden-lion',
      name: 'Hidden Lion',
      themeId: 'inline-top',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.hike,
      position: Offset(0.5, 0.13),
    ),
    paint: _hiddenLion,
  ),
  (
    template: StoryTemplate(
      id: 'muddy-paws',
      name: 'Muddy Paws',
      themeId: 'big-distance',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.walk,
      position: Offset(0.5, 0.15),
      style: StickerStyle(background: 0.3),
    ),
    paint: _muddyPaws,
  ),
  (
    template: StoryTemplate(
      id: 'mixtape',
      name: 'Mixtape',
      themeId: 'big-distance',
      format: ShareFormat.story,
      colours: _none,
      position: Offset(0.5, 0.17),
    ),
    paint: _mixtape,
  ),
  (
    template: StoryTemplate(
      id: 'race-kit',
      name: 'Race Kit',
      themeId: 'race-bib',
      format: ShareFormat.story,
      colours: _none,
      position: Offset(0.5, 0.25),
    ),
    paint: _raceKit,
  ),
  (
    template: StoryTemplate(
      id: 'gel-wall',
      name: 'Gel Wall',
      themeId: 'scoreboard',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.ride,
      position: Offset(0.5, 0.5),
    ),
    paint: _gelWall,
  ),
  (
    template: StoryTemplate(
      id: 'heavy-metal',
      name: 'Heavy Metal',
      themeId: 'big-time',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.workout,
      position: Offset(0.5, 0.17),
    ),
    paint: _heavyMetal,
  ),
  (
    template: StoryTemplate(
      id: 'reformer-light',
      name: 'Reformer Light',
      themeId: 'big-time',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.pilates,
    ),
    paint: _reformerLight,
  ),
  (
    template: StoryTemplate(
      id: 'mat-and-ring',
      name: 'Mat & Ring',
      themeId: 'time-calories',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.pilates,
    ),
    paint: _matAndRing,
  ),
  (
    template: StoryTemplate(
      id: 'the-hundred',
      name: 'The Hundred',
      themeId: 'big-time',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.pilates,
    ),
    paint: _theHundred,
  ),
  (
    template: StoryTemplate(
      id: 'prop-wall',
      name: 'Prop Wall',
      themeId: 'day-ticket',
      format: ShareFormat.story,
      colours: _none,
      sport: SportKind.pilates,
    ),
    paint: _propWall,
  ),
];
