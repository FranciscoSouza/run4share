// Draws the Instagram pieces for 2.6.0 from the app's own templates, fonts
// and pictures. Not part of the suite:
//   flutter test tool/store/render_instagram_test.dart
// INSTA_DIR (build/instagram), INSTA_ONLY (posts, update, pilates).
// One set for English and Portuguese followers alike (Francisco,
// 21 Dec 2026): few words, big, in English when words are needed; the
// captions carry the rest.
// Posts and the story are 6 s loops (the scenes' own loop) with a PNG
// cover; reels are longer. Video goes as raw frames (H.264, 30 fps) to
// ffmpeg, or to INSTA_ENCODER, a frames_to_mp4 built from
// tool/store/frames_to_mp4.swift.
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
    required this.pilates,
    required this.isHere,
    required this.guides,
    required this.snap,
    required this.yourWords,
    required this.yourStyle,
    required this.update,
    required this.now,
    required this.stores,
    required this.typed,
    required this.breaths,
    required this.counted,
  });

  final String asked;
  final String listened;
  final String pilates;
  final String isHere;
  final String guides;
  final String snap;
  final String yourWords;
  final String yourStyle;
  final String update;
  final String now;
  final String stores;
  final String typed;
  final String breaths;
  final String counted;
}

const l = Words(
  asked: 'NEW',
  listened: 'VERSION!',
  pilates: 'PILATES',
  isHere: 'TEMPLATES!',
  guides: 'ALIGNMENT',
  snap: 'GUIDES!',
  yourWords: 'YOUR TEXT,',
  yourStyle: 'YOUR STYLE!',
  update: 'UPDATE',
  now: 'NOW!',
  stores: 'App Store · Google Play',
  typed: 'Sunday reset',
  breaths: '100 BREATHS,',
  counted: 'COUNTED',
);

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

// ---------------------------------------------------------------- the reels

/// The update tour, about 15 s.
void updateReel(Canvas c, Size size, double at, Words l) {
  const h = 1920.0;
  if (at < 2.8) {
    glow(c, size, const Color(0xFF3A1F8F));
    headline(c, l.asked, l.listened, at + 0.3, top: 300, size: 150, end: 3.1);
    card(
      c,
      Offset(w / 2, h * 0.66 + 700 * (1 - out(span(at, 0.2, 0.8)))),
      520,
      picture('prop-wall', (c, s) => textLoop(c, s, at, l.typed, 3)),
    );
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
  } else {
    final t = at - 14;
    glow(c, size, const Color(0xFF3A1F8F));
    appMark(c, const Offset(w / 2, 760), 260 * out(span(t, 0, 0.5)) + 1, 1);
    headline(c, l.update, l.now, t, top: 950, size: 170, brightFirst: true);
    sub(c, l.stores, 1340, out(span(t, 0.5, 0.9)));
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

// ---------------------------------------------------------------- the posts

/// Posts and the story loop every 6 s, the scenes' own loop, so the cut
/// back to the start can't be seen.
const postSeconds = 6.0;

/// The guides on a card, over and over: dragged in, a tap as it lands,
/// held, then dragged away again.
void guidesLoop(Canvas c, Size size, double t) {
  final back = span(t, 4.6, 5.6);
  final p = back > 0 ? 1 - back : span(t, 0.6, 2);
  guidesOn(c, size, p, hold: (t > 0.4 && t < 2.8) || (t > 4.4 && t < 5.8));
  tapRing(c, size, span(t, 1.75, 2.35));
}

/// The words typed, then the looks going round; [first] picks the look.
void textLoop(Canvas c, Size size, double t, String s, int first) {
  dimmed(c, size);
  final letters = (s.length * span(t, 0.3, 1.4)).round();
  final look =
      t < 1.6 ? first : (first + 1 + ((t - 1.6) / 0.55).floor()) % looks.length;
  ownText(
    c,
    size,
    s.substring(0, letters),
    looks[look],
    caret: t < 1.6 && (t * 2.5).floor().isEven,
  );
}

/// Carousel posts (1080 x 1350) at [t] seconds into their loop.
void slide(Canvas c, Size size, int i, Words l, double t) {
  final h = size.height;
  const done = 9.0; // the words stay put: only the templates move
  final mid = (400 + h - 40) / 2;
  switch (i) {
    case 0:
      glow(c, size, const Color(0xFF3A1F8F));
      headline(c, l.asked, l.listened, done, top: 80, size: 150);
      card(
        c,
        Offset(w / 2 - 280, mid + 40),
        310,
        scene('carriage-glide', t),
        turn: -0.12,
      );
      card(
        c,
        Offset(w / 2 + 280, mid + 40),
        310,
        scene('hundred-breaths', t + 3),
        turn: 0.12,
      );
      card(
        c,
        Offset(w / 2, mid + 10),
        340,
        picture('mat-and-ring', (c, s) => textLoop(c, s, t, l.typed, 1)),
      );
    case 1:
      glow(c, size, const Color(0xFF8A5A16));
      headline(c, l.pilates, l.isHere, done, top: 80, size: 150);
      card(
        c,
        Offset(w / 2 - 200, mid + 20),
        390,
        scene('carriage-glide', t),
        turn: -0.06,
      );
      card(
        c,
        Offset(w / 2 + 200, mid + 40),
        390,
        scene('hundred-breaths', t),
        turn: 0.06,
      );
    case 2:
      glow(c, size, const Color(0xFF0F5E7A));
      headline(c, l.guides, l.snap, done, top: 80, size: 150);
      card(
        c,
        Offset(w / 2, mid + 30),
        460,
        picture('reformer-light', (c, s) => guidesLoop(c, s, t)),
      );
    case 3:
      glow(c, size, const Color(0xFF7A1F4A));
      headline(c, l.yourWords, l.yourStyle, done, top: 80, size: 150);
      for (final j in [0, 2, 1]) {
        card(
          c,
          Offset(w / 2 + (j - 1) * 320, mid + (j == 1 ? 10 : 50)),
          j == 1 ? 410 : 320,
          picture(
            const ['mat-and-ring', 'reformer-light', 'prop-wall'][j],
            (c, s) => textLoop(c, s, (t + j * 2) % postSeconds, l.typed, j * 2),
          ),
          turn: (j - 1) * 0.08,
        );
      }
    default:
      glow(c, size, const Color(0xFF3A1F8F));
      final beat = 1 + 0.04 * math.sin(t / postSeconds * 2 * math.pi * 2);
      appMark(c, Offset(w / 2, h * 0.34), 280 * beat, 1);
      headline(
        c,
        l.update,
        l.now,
        done,
        top: h * 0.34 + 210,
        size: 180,
        brightFirst: true,
      );
      sub(c, l.stores, h * 0.34 + 620, 1);
  }
}

/// The story (1080 x 1920): the first post, standing taller.
void story(Canvas c, Size size, Words l, double t) {
  glow(c, size, const Color(0xFF3A1F8F));
  headline(c, l.asked, l.listened, 9, top: 260, size: 190);
  // Clear of the reply bar at the foot.
  card(
    c,
    const Offset(w / 2 - 290, 1200),
    340,
    scene('carriage-glide', t),
    turn: -0.1,
  );
  card(
    c,
    const Offset(w / 2 + 290, 1200),
    340,
    scene('hundred-breaths', t + 3),
    turn: 0.1,
  );
  card(
    c,
    const Offset(w / 2, 1170),
    380,
    picture('reformer-light', (c, s) => guidesLoop(c, s, t)),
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
  void Function(Canvas, Size, double) paint, {
  Size size = const Size(w, 1920),
}) async {
  final wide = size.width.round();
  final tall = size.height.round();
  final encoder = Platform.environment['INSTA_ENCODER'];
  final ffmpeg = encoder != null
      ? await Process.start(encoder, ['$wide', '$tall', '$fps', path])
      : await Process.start('ffmpeg', [
          '-y', '-loglevel', 'error', //
          '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${wide}x$tall',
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
    'Instagram pieces for 2.6.0',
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
          for (final id in [
            'mat-and-ring',
            'reformer-light',
            'prop-wall',
          ])
            id: await load('assets/templates/$id.jpg'),
        };
        icon = await load('assets/icon/icon.png');
        final env = Platform.environment;
        final only = (env['INSTA_ONLY'] ?? 'posts,update,pilates').split(',');
        {
          const lang = 'en';
          final format = ActivityFormat(
            l10n: lookupAppLocalizations(const Locale(lang)),
            locale: lang,
            units: Units.km,
          );
          pilatesStats = SceneStats.of(
            sampleActivityFor(SportKind.pilates, name: 'Pilates'),
            format,
          );
          final out = Directory(env['INSTA_DIR'] ?? 'build/instagram')
            ..createSync(recursive: true);
          if (only.contains('posts')) {
            const size = Size(w, 1350);
            const tall = Size(w, 1920);
            for (var i = 0; i < 5; i++) {
              final name = '${out.path}/post-${i + 1}';
              await png('$name.png', size, (c) => slide(c, size, i, l, 2.5));
              await reel(
                '$name.mp4',
                postSeconds,
                (c, s, t) => slide(c, s, i, l, t),
                size: size,
              );
            }
            await png(
              '${out.path}/story.png',
              tall,
              (c) => story(c, tall, l, 2.5),
            );
            await reel(
              '${out.path}/story.mp4',
              postSeconds,
              (c, s, t) => story(c, s, l, t),
            );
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
