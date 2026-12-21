// Draws the Instagram pieces for 2.4.0 from the app's own templates, fonts
// and pictures. Not part of the suite:
//   flutter test tool/store/render_instagram_test.dart
// INSTA_DIR (build/instagram), INSTA_LANGS (en,pt), INSTA_ONLY (stills,
// update, pilates). Reels go through ffmpeg as raw frames (H.264, 30 fps).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/text/own_text.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../preview/text_preview_test.dart' show loadTextFonts;
import '../preview/theme_preview_test.dart' show loadPreviewFonts;

const w = 1080.0;
const ink = Color(0xFF060A12);
const lime = Color(0xFFC6FF4D);
const sky = Color(0xFF3FB8FF);
const guide = Color(0xFF4CC9FF);
const fps = 30;

double span(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);
double out(double x) => 1 - math.pow(1 - x, 3).toDouble();

/// A little past the mark, then back: the sticker landing on the line.
double settle(double x) =>
    x >= 1 ? 1 : 1 - math.pow(1 - x, 3) * math.cos(x * math.pi * 1.5);

class Words {
  const Words({
    required this.asked,
    required this.listened,
    required this.version,
    required this.chips,
    required this.pilates,
    required this.isHere,
    required this.pilatesSub,
    required this.guides,
    required this.snap,
    required this.guidesSub,
    required this.yourWords,
    required this.yourStyle,
    required this.textSub,
    required this.update,
    required this.now,
    required this.thanks,
    required this.stores,
    required this.typed,
    required this.breaths,
    required this.counted,
  });

  final String asked;
  final String listened;
  final String version;
  final List<String> chips;
  final String pilates;
  final String isHere;
  final String pilatesSub;
  final String guides;
  final String snap;
  final String guidesSub;
  final String yourWords;
  final String yourStyle;
  final String textSub;
  final String update;
  final String now;
  final String thanks;
  final String stores;
  final String typed;
  final String breaths;
  final String counted;
}

const words = {
  'en': Words(
    asked: 'YOU ASKED.',
    listened: 'WE LISTENED.',
    version: "What's new in run4share 2.4",
    chips: ['Pilates', 'Alignment guides', 'Your own text'],
    pilates: 'PILATES',
    isHere: 'IS HERE',
    pilatesSub: '4 picture templates · 2 videos',
    guides: 'GUIDES THAT',
    snap: 'SNAP INTO LINE',
    guidesSub: 'Feel a gentle tap when it lines up',
    yourWords: 'YOUR WORDS,',
    yourStyle: 'YOUR STYLE',
    textSub: '7 fonts · any colour · a pill or a shadow',
    update: 'UPDATE',
    now: 'NOW',
    thanks: 'Thank you for every message and review.',
    stores: 'App Store · Google Play',
    typed: 'Sunday reset',
    breaths: '100 BREATHS,',
    counted: 'COUNTED',
  ),
  'pt': Words(
    asked: 'VOCÊS PEDIRAM.',
    listened: 'A GENTE OUVIU.',
    version: 'Novidades do run4share 2.4',
    chips: ['Pilates', 'Guias de alinhamento', 'Seu próprio texto'],
    pilates: 'O PILATES',
    isHere: 'CHEGOU',
    pilatesSub: '4 modelos de foto · 2 vídeos',
    guides: 'GUIAS QUE',
    snap: 'ALINHAM TUDO',
    guidesSub: 'Sinta um toque leve quando alinhar',
    yourWords: 'SUAS PALAVRAS,',
    yourStyle: 'SEU ESTILO',
    textSub: '7 fontes · qualquer cor · fundo ou sombra',
    update: 'ATUALIZE',
    now: 'AGORA',
    thanks: 'Obrigado por cada mensagem e avaliação.',
    stores: 'App Store · Google Play',
    typed: 'Domingo zen',
    breaths: '100 RESPIRAÇÕES,',
    counted: 'CONTADAS',
  ),
};

late Map<String, ui.Image> pictures;
late ui.Image icon;
late SceneStats pilatesStats;

void text(
  Canvas c,
  String s,
  Offset at,
  double size, {
  bool bright = false,
  double alpha = 1,
  String family = 'BarlowCondensed',
  FontWeight weight = FontWeight.w800,
  bool italic = true,
  Color colour = Colors.white,
  double maxWidth = w - 120,
}) {
  final p = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: family,
        fontWeight: weight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        fontSize: size,
        height: 1.05,
        foreground: Paint()
          ..color = colour.withValues(alpha: alpha * colour.a)
          ..shader = bright
              ? ui.Gradient.linear(
                  Offset(at.dx - s.length * size * 0.22, 0),
                  Offset(at.dx + s.length * size * 0.22, 0),
                  [
                    lime.withValues(alpha: alpha),
                    const Color(0xFF54E3C2).withValues(alpha: alpha),
                    sky.withValues(alpha: alpha),
                  ],
                  [0, 0.55, 1],
                )
              : null,
      ),
    ),
  )..layout();
  // A line too wide is drawn smaller.
  if (p.width > maxWidth) {
    text(
      c,
      s,
      at,
      size * maxWidth / p.width,
      bright: bright,
      alpha: alpha,
      family: family,
      weight: weight,
      italic: italic,
      colour: colour,
      maxWidth: maxWidth,
    );
    return;
  }
  p.paint(c, Offset(at.dx - p.width / 2, at.dy));
}

/// Two lines rising in, one bright; gone by [end] when it's given.
void headline(
  Canvas c,
  String one,
  String two,
  double t, {
  double top = 150,
  double size = 128,
  double? end,
  bool brightFirst = false,
}) {
  final gone = end == null ? 0.0 : span(t, end - 0.25, end);
  final a = out(span(t, 0, 0.4));
  final b = out(span(t, 0.12, 0.52));
  text(
    c,
    one,
    Offset(w / 2, top + 40 * (1 - a)),
    size,
    bright: brightFirst,
    alpha: a * (1 - gone),
  );
  text(
    c,
    two,
    Offset(w / 2, top + size * 1.0 + 40 * (1 - b)),
    size,
    bright: !brightFirst,
    alpha: b * (1 - gone),
  );
}

void sub(Canvas c, String s, double y, double alpha) => text(
      c,
      s,
      Offset(w / 2, y),
      40,
      family: 'Inter',
      weight: FontWeight.w500,
      italic: false,
      colour: const Color(0xE6FFFFFF),
      alpha: alpha,
    );

void glow(Canvas c, Size size, Color colour) => c
  ..drawRect(Offset.zero & size, Paint()..color = ink)
  ..drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(w / 2, size.height * 0.62),
        size.height * 0.55,
        [colour, ink],
      ),
  );

/// A 9:16 post in a phone-like card centred on [at].
void card(
  Canvas c,
  Offset at,
  double width,
  void Function(Canvas, Size) paint, {
  double turn = 0,
  double alpha = 1,
}) {
  final size = Size(width, width * 16 / 9);
  final box = Rect.fromCenter(
    center: Offset.zero,
    width: size.width,
    height: size.height,
  );
  final r = Radius.circular(width * 0.08);
  c
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(turn)
    ..drawRRect(
      RRect.fromRectAndRadius(box.translate(0, 24), r),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    )
    ..drawRRect(
      RRect.fromRectAndRadius(box.inflate(12), r * 1.2),
      Paint()..color = const Color(0xFF0B0D11).withValues(alpha: alpha),
    )
    ..clipRRect(RRect.fromRectAndRadius(box, r))
    ..translate(box.left, box.top)
    ..saveLayer(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: alpha),
    );
  paint(c, size);
  c
    ..restore()
    ..restore();
}

void Function(Canvas, Size) scene(String id, double t) =>
    (c, size) => paintVideoTemplate(
          c,
          size,
          videoTemplates.firstWhere((v) => v.id == id),
          t % 6,
          pilatesStats,
          watermark: false,
        );

void Function(Canvas, Size) picture(
  String id, [
  void Function(Canvas, Size)? over,
]) =>
    (c, size) {
      final image = pictures[id]!;
      c.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
      over?.call(c, size);
    };

/// The guides on a card: a sticker dragged onto the centre lines.
/// [p] runs 0 → 1 as it lands; [hold] shows the finger and safe area.
void guidesOn(Canvas c, Size size, double p, {required bool hold}) {
  final k = size.width / 1080;
  final centre = Offset(size.width / 2, size.height / 2);
  final from = centre + Offset(230 * k, 420 * k);
  final at = Offset.lerp(from, centre, settle(p))!;
  final near = (at - centre).distance < 40 * k;
  if (hold) {
    // The safe area, dashed.
    final safe = Rect.fromLTRB(
      size.width * 0.06,
      size.height * 0.07,
      size.width * 0.94,
      size.height * 0.88,
    );
    final dash = Paint()
      ..color = guide.withValues(alpha: 0.55)
      ..strokeWidth = 4 * k
      ..style = PaintingStyle.stroke;
    final path = Path()..addRect(safe);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 36 * k) {
        c.drawPath(m.extractPath(d, d + 18 * k), dash);
      }
    }
  }
  if (near) {
    final line = Paint()
      ..color = guide
      ..strokeWidth = 6 * k;
    c
      ..drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height),
        line,
      )
      ..drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        line,
      );
  }
  // The sticker: the workout's time and what it was.
  text(
    c,
    '52:30',
    at - Offset(0, 150 * k),
    230 * k,
    colour: const Color(0xFF14120F),
    maxWidth: size.width,
  );
  text(
    c,
    'PILATES · SUNDAY',
    at + Offset(0, 95 * k),
    44 * k,
    family: 'Inter',
    weight: FontWeight.w700,
    italic: false,
    colour: const Color(0xFF14120F),
    maxWidth: size.width,
  );
  if (hold) {
    c.drawCircle(
      at + Offset(70 * k, 60 * k),
      58 * k,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }
}

/// The tap as it lands: a ring growing from the sticker.
void tapRing(Canvas c, Size size, double t) {
  if (t <= 0 || t >= 1) return;
  final k = size.width / 1080;
  c.drawCircle(
    Offset(size.width / 2, size.height / 2),
    (120 + 260 * out(t)) * k,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10 * k
      ..color = guide.withValues(alpha: 1 - t),
  );
}

/// The typed words in one of the seven looks.
void ownText(
  Canvas c,
  Size size,
  String s,
  TextLook look, {
  bool caret = false,
}) {
  final scale = size.width / 1080;
  final style = look.textStyle(scale: scale);
  final p = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    text: TextSpan(text: look.shown(s), style: style),
  )..layout(maxWidth: 940 * scale);
  final pad = look.padding(scale: scale);
  final box = Rect.fromCenter(
    center: Offset(size.width / 2, size.height * 0.42),
    width: p.width + pad.horizontal,
    height: p.height + pad.vertical,
  );
  final deco = look.decoration(scale: scale);
  if (deco != null) {
    c.drawRRect(
      RRect.fromRectAndRadius(box, deco.borderRadius!.resolve(null).topLeft),
      Paint()..color = deco.color!,
    );
  }
  p.paint(c, box.topLeft + Offset(pad.left, pad.top));
  if (caret) {
    c.drawRect(
      Rect.fromLTWH(
        box.left + pad.left + p.width + 6 * scale,
        box.top + pad.top,
        6 * scale,
        p.height,
      ),
      Paint()..color = style.color!,
    );
  }
}

const looks = [
  TextLook(font: TextFont.pacifico, size: 130),
  TextLook(font: TextFont.archivo, colour: Color(0xFFFFC93C), pill: true),
  TextLook(font: TextFont.playfair, colour: Color(0xFF14120F), size: 130),
  TextLook(font: TextFont.caveat, colour: Color(0xFF0077BD), size: 150),
  TextLook(font: TextFont.mono, colour: Color(0xFFF0655C), pill: true),
  TextLook(colour: Color(0xFF4FC47F), size: 150),
  TextLook(font: TextFont.inter, colour: Color(0xFF4CC9FF), pill: true),
];

void dimmed(Canvas c, Size size) => c.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x40000000),
    );

void appMark(Canvas c, Offset centre, double side, double alpha) {
  final box = Rect.fromCenter(center: centre, width: side, height: side);
  c
    ..save()
    ..clipRRect(RRect.fromRectAndRadius(box, Radius.circular(side * 0.22)))
    ..drawImageRect(
      icon,
      Rect.fromLTWH(0, 0, icon.width.toDouble(), icon.height.toDouble()),
      box,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: alpha),
    )
    ..restore();
}

void chips(Canvas c, List<String> items, double y, double t) {
  for (final (i, s) in items.indexed) {
    final a = out(span(t, 0.5 + i * 0.18, 0.9 + i * 0.18));
    if (a == 0) continue;
    final p = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: s,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          fontSize: 44,
          color: Colors.white,
        ),
      ),
    )..layout();
    final yy = y + i * 120 + 30 * (1 - a);
    final box = Rect.fromCenter(
      center: Offset(w / 2, yy),
      width: p.width + 90,
      height: 96,
    );
    c
      ..drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(48)),
        Paint()..color = Colors.white.withValues(alpha: 0.12 * a),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(48)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = lime.withValues(alpha: 0.7 * a),
      )
      ..saveLayer(
        box.inflate(4),
        Paint()..color = Colors.white.withValues(alpha: a),
      );
    p.paint(c, Offset(w / 2 - p.width / 2, yy - p.height / 2));
    c.restore();
  }
}

// ---------------------------------------------------------------- the reels

/// The update tour, about 15 s.
void updateReel(Canvas c, Size size, double at, Words l) {
  const h = 1920.0;
  if (at < 2.8) {
    glow(c, size, const Color(0xFF3A1F8F));
    headline(c, l.asked, l.listened, at + 0.3, top: 300, size: 150, end: 3.1);
    sub(c, l.version, 640, out(span(at, 0.6, 1)) * (1 - span(at, 2.55, 2.8)));
    chips(c, l.chips, 1000, at);
  } else if (at < 6.6) {
    final t = at - 2.8;
    glow(c, size, const Color(0xFF8A5A16));
    final rise = out(span(t, 0, 0.6));
    card(
      c,
      Offset(w / 2 - 230, h * 0.6 + 800 * (1 - rise)),
      420,
      scene('carriage-glide', t + 1),
      turn: -0.07,
    );
    final rise2 = out(span(t, 0.2, 0.8));
    card(
      c,
      Offset(w / 2 + 230, h * 0.62 + 800 * (1 - rise2)),
      420,
      scene('hundred-breaths', t + 2),
      turn: 0.07,
    );
    headline(c, l.pilates, l.isHere, t, end: 3.8);
    sub(
      c,
      l.pilatesSub,
      450,
      out(span(t, 0.5, 0.9)) * (1 - span(t, 3.55, 3.8)),
    );
  } else if (at < 10.8) {
    final t = at - 6.6;
    glow(c, size, const Color(0xFF0F5E7A));
    final p = span(t, 0.6, 2);
    card(
      c,
      const Offset(w / 2, h * 0.62),
      620,
      picture('reformer-light', (c, s) {
        guidesOn(c, s, p, hold: t < 3.0);
        tapRing(c, s, span(t, 1.75, 2.35));
      }),
      alpha: out(span(t, 0, 0.35)),
    );
    headline(c, l.guides, l.snap, t, end: 4.2);
    sub(c, l.guidesSub, 450, out(span(t, 0.5, 0.9)) * (1 - span(t, 3.95, 4.2)));
  } else if (at < 14) {
    final t = at - 10.8;
    glow(c, size, const Color(0xFF7A1F4A));
    final letters = (l.typed.length * span(t, 0.3, 1.2)).round();
    final cycle = t < 1.4 ? 0 : ((t - 1.4) / 0.26).floor() % looks.length;
    card(
      c,
      const Offset(w / 2, h * 0.62),
      620,
      picture('mat-and-ring', (c, s) {
        dimmed(c, s);
        ownText(
          c,
          s,
          l.typed.substring(0, letters),
          looks[cycle],
          caret: t < 1.4 && (t * 2.5).floor().isEven,
        );
      }),
      alpha: out(span(t, 0, 0.35)),
    );
    headline(c, l.yourWords, l.yourStyle, t, end: 3.2);
    sub(c, l.textSub, 450, out(span(t, 0.5, 0.9)) * (1 - span(t, 2.95, 3.2)));
  } else {
    final t = at - 14;
    glow(c, size, const Color(0xFF3A1F8F));
    appMark(c, const Offset(w / 2, 760), 260 * out(span(t, 0, 0.5)) + 1, 1);
    headline(c, l.update, l.now, t, top: 950, size: 170, brightFirst: true);
    sub(c, l.thanks, 1340, out(span(t, 0.5, 0.9)));
    sub(c, l.stores, 1410, out(span(t, 0.7, 1.1)));
  }
}

const updateSeconds = 16.0;

/// Pilates, about 11 s: each video in a large card under its words (full
/// screen, the words sat on the scene's own figures).
void pilatesReel(Canvas c, Size size, double at, Words l) {
  const at0 = Offset(w / 2, 1180);
  if (at < 5) {
    glow(c, size, const Color(0xFF8A5A16));
    card(
      c,
      at0 + Offset(0, 700 * (1 - out(span(at, 0, 0.6)))),
      700,
      scene('carriage-glide', at),
    );
    headline(c, l.pilates, l.isHere, at, top: 120, size: 150, end: 4.9);
  } else if (at < 9.6) {
    final t = at - 5;
    glow(c, size, const Color(0xFFA0442A));
    card(
      c,
      at0,
      700,
      scene('hundred-breaths', t),
      alpha: out(span(t, 0, 0.35)),
    );
    headline(c, l.breaths, l.counted, t, top: 120, size: 150, end: 4.5);
  } else {
    final t = at - 9.6;
    glow(c, size, const Color(0xFF8A5A16));
    appMark(c, const Offset(w / 2, 760), 240, out(span(t, 0, 0.3)));
    headline(c, l.update, l.now, t, top: 950, size: 170, brightFirst: true);
    sub(c, l.stores, 1340, out(span(t, 0.4, 0.8)));
  }
}

const pilatesSeconds = 11.6;

// --------------------------------------------------------------- the stills

/// Carousel slides (1080 x 1350) and the story (1080 x 1920).
void slide(Canvas c, Size size, int i, Words l) {
  final h = size.height;
  const done = 9.0; // headlines fully in
  // Cards sit between the words (to about 440) and the foot.
  final mid = (440 + h - 50) / 2;
  switch (i) {
    case 0:
      glow(c, size, const Color(0xFF3A1F8F));
      headline(c, l.asked, l.listened, done, top: 110, size: 130);
      sub(c, l.version, 400, 1);
      card(
        c,
        Offset(w / 2 - 270, mid + 30),
        300,
        scene('carriage-glide', 3),
        turn: -0.12,
      );
      card(
        c,
        Offset(w / 2 + 270, mid + 30),
        300,
        scene('hundred-breaths', 4.5),
        turn: 0.12,
      );
      card(
        c,
        Offset(w / 2, mid),
        330,
        picture('mat-and-ring', (c, s) {
          dimmed(c, s);
          ownText(c, s, l.typed, looks[1]);
        }),
      );
    case 1:
      glow(c, size, const Color(0xFF8A5A16));
      headline(c, l.pilates, l.isHere, done, top: 90, size: 130);
      sub(c, l.pilatesSub, 370, 1);
      card(
        c,
        Offset(w / 2 - 200, mid),
        380,
        picture('reformer-light'),
        turn: -0.06,
      );
      card(
        c,
        Offset(w / 2 + 200, mid + 20),
        380,
        scene('carriage-glide', 4),
        turn: 0.06,
      );
    case 2:
      glow(c, size, const Color(0xFF0F5E7A));
      headline(c, l.guides, l.snap, done, top: 90, size: 130);
      sub(c, l.guidesSub, 370, 1);
      card(
        c,
        Offset(w / 2, mid),
        440,
        picture('reformer-light', (c, s) {
          guidesOn(c, s, 1, hold: true);
          tapRing(c, s, 0.35);
        }),
      );
    case 3:
      glow(c, size, const Color(0xFF7A1F4A));
      headline(c, l.yourWords, l.yourStyle, done, top: 90, size: 130);
      sub(c, l.textSub, 370, 1);
      for (final (j, look) in [looks[1], looks[0], looks[4]].indexed) {
        card(
          c,
          Offset(w / 2 + (j - 1) * 320, mid + (j == 1 ? -10 : 30)),
          j == 1 ? 400 : 320,
          picture(
            j == 1 ? 'reformer-light' : 'mat-and-ring',
            (c, s) {
              dimmed(c, s);
              ownText(c, s, l.typed, look);
            },
          ),
          turn: (j - 1) * 0.08,
        );
      }
    default:
      glow(c, size, const Color(0xFF3A1F8F));
      appMark(c, Offset(w / 2, h * 0.3), 240, 1);
      headline(
        c,
        l.update,
        l.now,
        done,
        top: h * 0.3 + 190,
        size: 170,
        brightFirst: true,
      );
      sub(c, l.thanks, h * 0.3 + 560, 1);
      sub(c, l.stores, h * 0.3 + 630, 1);
  }
}

/// The story: the cover, standing taller.
void story(Canvas c, Size size, Words l) {
  glow(c, size, const Color(0xFF3A1F8F));
  headline(c, l.asked, l.listened, 9, top: 230, size: 150);
  sub(c, l.version, 570, 1);
  chips(c, l.chips, 740, 9);
  // Clear of the reply bar at the foot.
  card(
    c,
    const Offset(w / 2 - 260, 1410),
    300,
    scene('carriage-glide', 3),
    turn: -0.1,
  );
  card(
    c,
    const Offset(w / 2 + 260, 1410),
    300,
    picture('reformer-light', (c, s) => guidesOn(c, s, 1, hold: true)),
    turn: 0.1,
  );
}

// ------------------------------------------------------------------ output

Future<ui.Image> draw(Size size, void Function(Canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  return recorder
      .endRecording()
      .toImage(size.width.round(), size.height.round());
}

Future<void> png(String path, Size size, void Function(Canvas) paint) async {
  final image = await draw(size, paint);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
}

Future<void> reel(
  String path,
  double seconds,
  void Function(Canvas, Size, double) paint,
) async {
  const size = Size(w, 1920);
  final ffmpeg = await Process.start('ffmpeg', [
    '-y', '-loglevel', 'error', //
    '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '1080x1920',
    '-r', '$fps', '-i', '-',
    '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '18',
    '-preset', 'medium', '-movflags', '+faststart', path,
  ]);
  final errors = ffmpeg.stderr.transform(const SystemEncoding().decoder).join();
  for (var f = 0; f < (seconds * fps).round(); f++) {
    final image = await draw(size, (c) => paint(c, size, f / fps));
    final data = await image.toByteData();
    image.dispose();
    ffmpeg.stdin.add(data!.buffer.asUint8List());
    await ffmpeg.stdin.flush();
  }
  await ffmpeg.stdin.close();
  final code = await ffmpeg.exitCode;
  if (code != 0) throw StateError('ffmpeg $code: ${await errors}');
}

void main() {
  testWidgets(
    'Instagram pieces for 2.4.0',
    (tester) async {
      await tester.runAsync(() async {
        await loadPreviewFonts();
        await loadTextFonts();
        await initializeDateFormatting();
        Future<ui.Image> load(String path) async {
          final codec =
              await ui.instantiateImageCodec(File(path).readAsBytesSync());
          return (await codec.getNextFrame()).image;
        }

        pictures = {
          for (final id in ['mat-and-ring', 'reformer-light'])
            id: await load('assets/templates/$id.jpg'),
        };
        icon = await load('assets/icon/icon.png');
        final env = Platform.environment;
        final only = (env['INSTA_ONLY'] ?? 'stills,update,pilates').split(',');
        for (final lang in (env['INSTA_LANGS'] ?? 'en,pt').split(',')) {
          final l = words[lang]!;
          final format = ActivityFormat(
            l10n: lookupAppLocalizations(Locale(lang)),
            locale: lang,
            units: Units.km,
          );
          pilatesStats = SceneStats.of(
            sampleActivityFor(SportKind.pilates, name: 'Pilates'),
            format,
          );
          final out =
              Directory('${env['INSTA_DIR'] ?? 'build/instagram'}/$lang')
                ..createSync(recursive: true);
          if (only.contains('stills')) {
            for (var i = 0; i < 5; i++) {
              const size = Size(w, 1350);
              await png(
                '${out.path}/post-${i + 1}.png',
                size,
                (c) => slide(c, size, i, l),
              );
            }
            const tall = Size(w, 1920);
            await png('${out.path}/story.png', tall, (c) => story(c, tall, l));
          }
          if (only.contains('update')) {
            await reel(
              '${out.path}/reel-update.mp4',
              updateSeconds,
              (c, s, t) => updateReel(c, s, t, l),
            );
          }
          if (only.contains('pilates')) {
            await reel(
              '${out.path}/reel-pilates.mp4',
              pilatesSeconds,
              (c, s, t) => pilatesReel(c, s, t, l),
            );
          }
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 40)),
  );
}
