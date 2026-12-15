// Draws the store's preview video frame by frame, from the app's own
// templates and map. Not part of the suite. Raw RGBA frames go to PREVIEW_OUT
// (a pipe into tool/store/encode.swift); PIECES_DIR holds what
// render_pieces_test.dart made. PREVIEW_STILLS=1 writes a few PNGs instead.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../preview/theme_preview_test.dart' show loadPreviewFonts;

const w = 886.0;
const h = 1920.0;
const lime = Color(0xFFC6FF4D);
const sky = Color(0xFF3FB8FF);

double span(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);
double out(double x) => 1 - math.pow(1 - x, 3).toDouble();

void main() {
  testWidgets(
    'preview video',
    (tester) async {
      await tester.runAsync(() async {
        await loadPreviewFonts();
        await initializeDateFormatting();
        final env = Platform.environment;
        final format = ActivityFormat(
          l10n: lookupAppLocalizations(const Locale('en')),
          locale: 'en',
          units: Units.km,
        );
        Future<ui.Image> load(String path) async {
          final codec = await ui.instantiateImageCodec(
            File(path).readAsBytesSync(),
          );
          return (await codec.getNextFrame()).image;
        }

        final pieces = env['PIECES_DIR'] ?? 'build/store';
        final pictures = <String, ui.Image>{
          for (final id in [
            'race-day',
            'cat-nap',
            'gel-wall',
            'run-receipt',
            'heavy-metal',
            'sunrise-half',
            'hidden-lion',
            'muddy-paws',
          ])
            id: await load('$pieces/p-$id.png'),
        };
        final settings = await load('$pieces/s-privacy.png');
        final stats = {
          for (final t in videoTemplates)
            t.id: SceneStats.of(
              sampleActivityFor(t.sport, name: 'Sample'),
              format,
            ),
        };
        final run = sampleActivityFor(SportKind.run, name: 'Morning Run');
        final open = MapScene.of(run, format, const RoutePrivacy())!;
        final hidden = MapScene.of(
          run,
          format,
          const RoutePrivacy(hide: true, angle: 1),
        )!;

        void text(
          Canvas c,
          String s,
          double y,
          double size, {
          bool bright = false,
          double alpha = 1,
          String? family,
        }) {
          final p = TextPainter(
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            text: TextSpan(
              text: s,
              style: TextStyle(
                fontFamily: family ?? 'BarlowCondensed',
                fontWeight: family == null ? FontWeight.w800 : FontWeight.w500,
                fontStyle: family == null ? FontStyle.italic : FontStyle.normal,
                fontSize: size,
                height: 1,
                foreground: Paint()
                  ..color = Colors.white.withValues(alpha: alpha)
                  ..shader = bright
                      ? ui.Gradient.linear(
                          Offset.zero,
                          Offset(s.length * size * 0.4, 0),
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
          // A line too wide for the picture is drawn smaller.
          if (p.width > w - 60) {
            text(
              c,
              s,
              y,
              size * (w - 60) / p.width,
              bright: bright,
              alpha: alpha,
              family: family,
            );
            return;
          }
          p.paint(c, Offset((w - p.width) / 2, y));
        }

        void headline(
          Canvas c,
          String one,
          String two,
          double t,
          double end, {
          bool first = false,
        }) {
          final gone = span(t, end - 0.25, end);
          final a = out(span(t, 0, 0.4));
          final b = out(span(t, 0.15, 0.55));
          text(
            c,
            one,
            130 + 40 * (1 - a),
            118,
            bright: first,
            alpha: a * (1 - gone),
          );
          text(
            c,
            two,
            246 + 40 * (1 - b),
            118,
            bright: !first,
            alpha: b * (1 - gone),
          );
        }

        void glow(Canvas c, Color colour) => c.drawRect(
              const Rect.fromLTWH(0, 0, w, h),
              Paint()
                ..shader = ui.Gradient.radial(
                  const Offset(w / 2, 1150),
                  950,
                  [colour, const Color(0xFF060A12)],
                ),
            );

        /// A post in a rounded card, centred on [x], [y].
        void post(
          Canvas c,
          double x,
          double y,
          double width,
          void Function(Canvas, Size) paint, {
          double turn = 0,
          bool frame = false,
        }) {
          final size = Size(width, width * 16 / 9);
          final box = Rect.fromCenter(
            center: Offset.zero,
            width: size.width,
            height: size.height,
          );
          final r = Radius.circular(width * 0.085);
          c
            ..save()
            ..translate(x, y)
            ..rotate(turn)
            ..drawRRect(
              RRect.fromRectAndRadius(box.translate(0, 26), r),
              Paint()
                ..color = const Color(0x99000000)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
            );
          if (frame) {
            c
              ..drawRRect(
                RRect.fromRectAndRadius(box.inflate(17), r * 1.25),
                Paint()..color = const Color(0xFF39414D),
              )
              ..drawRRect(
                RRect.fromRectAndRadius(box.inflate(14), r * 1.2),
                Paint()..color = const Color(0xFF0B0D11),
              );
          }
          c
            ..clipRRect(RRect.fromRectAndRadius(box, r))
            ..translate(box.left, box.top);
          paint(c, size);
          c.restore();
        }

        void Function(Canvas, Size) moving(String id, double t) =>
            (c, size) => paintVideoTemplate(
                  c,
                  size,
                  videoTemplates.firstWhere((v) => v.id == id),
                  t % 6,
                  stats[id]!,
                  watermark: false,
                );
        void Function(Canvas, Size) still(String id) => (c, size) {
              final image = pictures[id]!;
              c.drawImageRect(
                image,
                Rect.fromLTWH(
                  0,
                  0,
                  image.width.toDouble(),
                  image.height.toDouble(),
                ),
                Offset.zero & size,
                Paint()..filterQuality = FilterQuality.medium,
              );
            };

        void wall(Canvas c, double t, {double dim = 0}) {
          const columns = [
            [
              'v king',
              'p race-day',
              'v city-lights',
              'p cat-nap',
              'v neon-gym',
            ],
            [
              'v fetch',
              'p gel-wall',
              'v rio-sunrise',
              'p heavy-metal',
              'v loud',
            ],
            [
              'v in-bloom',
              'p run-receipt',
              'v on-top',
              'p muddy-paws',
              'v open-road',
            ],
            [
              'v velodrome',
              'p hidden-lion',
              'v lavender-sunset',
              'p sunrise-half',
              'v cap-on',
            ],
          ];
          const cw = 290.0;
          const ch = cw * 16 / 9 + 24;
          c
            ..save()
            ..translate(w / 2, 1150)
            ..rotate(-0.16);
          for (final (i, column) in columns.indexed) {
            final move = (i.isEven ? 1 : -1) * t * 90;
            for (final (j, name) in column.indexed) {
              final y = (j * ch + move + 5 * ch) % (5 * ch) - 2.5 * ch + ch / 2;
              final id = name.substring(2);
              post(
                c,
                (i - 1.5) * (cw + 24),
                y,
                cw,
                name.startsWith('v') ? moving(id, 3.2 + t * 0.35) : still(id),
              );
            }
          }
          c
            ..restore()
            ..drawRect(
              const Rect.fromLTWH(0, 0, w, h),
              Paint()
                ..shader = ui.Gradient.linear(
                  const Offset(0, 330),
                  const Offset(0, 640),
                  [const Color(0xFF060A12), const Color(0x00060A12)],
                ),
            )
            ..drawRect(
              const Rect.fromLTWH(0, 0, w, h),
              Paint()..color = Color.fromRGBO(6, 10, 18, dim),
            );
        }

        /// The route behind everything, drawing itself through the video.
        void route(Canvas c, double t) {
          final path = Path()
            ..moveTo(-40, 1700)
            ..cubicTo(160, 1900, -60, 900, 120, 620)
            ..cubicTo(300, 360, 700, 420, 820, 700)
            ..cubicTo(960, 1060, 760, 1500, 840, 1720)
            ..cubicTo(860, 1800, 900, 1840, 940, 1850);
          final metric = path.computeMetrics().first;
          final part =
              metric.extractPath(0, metric.length * out(span(t, 0, 1.6)));
          for (final (width, alpha) in [
            (40.0, 0.10),
            (24.0, 0.2),
            (9.0, 1.0),
          ]) {
            c.drawPath(
              part,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeCap = StrokeCap.round
                ..strokeWidth = width
                ..color = lime.withValues(alpha: alpha),
            );
          }
        }

        const clips = [
          ('king', 2.0, Color(0xFF9C3A14)),
          ('neon-gym', 2.4, Color(0xFF6B1F7A)),
          ('on-top', 1.6, Color(0xFFA83A3A)),
          ('northern-lights', 2.4, Color(0xFF0F6E6A)),
          ('velodrome', 2.2, Color(0xFF8A5A16)),
          ('fetch', 2.2, Color(0xFF12806F)),
        ];
        const each = 1.15;

        void frame(Canvas c, double at) {
          c.drawRect(
            const Rect.fromLTWH(0, 0, w, h),
            Paint()..color = const Color(0xFF060A12),
          );
          if (at < 2.8) {
            wall(c, at);
            // Readable from the very first frame.
            headline(c, 'EVERY WORKOUT', 'HAS A STORY', at + 0.6, 3.4);
          } else if (at < 8) {
            final t = at - 2.8;
            glow(c, const Color(0xFF3A1F8F));
            route(c, t);
            final rise = out(span(t, 0, 0.55));
            post(
              c,
              w / 2,
              1170 + 900 * (1 - rise),
              680,
              (c, size) => open.paint(
                c,
                size,
                math.min(5.9, t * 1.35),
                MapVideo(
                  activityId: 1,
                  photoId: mapColours[4].photoId,
                  layout: MapLayout.big,
                  seconds: 6,
                ),
              ),
              frame: true,
            );
            headline(c, 'WATCH YOUR ROUTE', 'DRAW ITSELF', t, 5.2);
          } else if (at < 8 + each * clips.length) {
            final t = at - 8;
            final i = (t / each).floor().clamp(0, clips.length - 1);
            final local = t - i * each;
            final p = out(span(local, 0, 0.35));
            glow(
              c,
              Color.lerp(clips[math.max(0, i - 1)].$3, clips[i].$3, p)!,
            );
            if (i > 0 && p < 1) {
              post(
                c,
                w / 2 - 900 * p,
                1170,
                680,
                moving(clips[i - 1].$1, clips[i - 1].$2 + local + each),
                turn: -0.12 * p,
                frame: true,
              );
            }
            post(
              c,
              w / 2 + 900 * (1 - p),
              1170,
              680,
              moving(clips[i].$1, clips[i].$2 + local),
              turn: 0.12 * (1 - p),
              frame: true,
            );
            headline(
              c,
              '35 VIDEOS',
              'WITH YOUR NUMBERS',
              t,
              each * clips.length,
              first: true,
            );
          } else if (at < 18.4) {
            final t = at - 8 - each * clips.length;
            glow(c, const Color(0xFF0E7CC4));
            final rise = out(span(t, 0, 0.5));
            final on = out(span(t, 1.1, 1.5));
            final video = MapVideo(
              activityId: 1,
              photoId: mapColours[1].photoId,
              layout: MapLayout.big,
            );
            post(
              c,
              w / 2,
              1130 + 900 * (1 - rise),
              640,
              (c, size) {
                open.paint(c, size, 9.6, video);
                if (on > 0) {
                  c.saveLayer(
                    Offset.zero & size,
                    Paint()..color = Color.fromRGBO(0, 0, 0, on),
                  );
                  hidden.paint(c, size, 9.6, video);
                  c.restore();
                }
              },
              frame: true,
            );
            final pop = out(span(t, 0.45, 0.85));
            if (pop > 0) {
              final box = Rect.fromLTWH(43, 1640 + 60 * (1 - pop), 800, 126);
              c
                ..saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, pop))
                ..drawRRect(
                  RRect.fromRectAndRadius(
                    box.translate(0, 20),
                    const Radius.circular(30),
                  ),
                  Paint()
                    ..color = const Color(0x88000000)
                    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
                )
                ..save()
                ..clipRRect(
                  RRect.fromRectAndRadius(box, const Radius.circular(30)),
                )
                // The app's own row, from the Settings screen (1320 wide).
                ..drawImageRect(
                  settings,
                  const Rect.fromLTWH(52, 378, 1216, 188),
                  box,
                  Paint()..filterQuality = FilterQuality.medium,
                );
              // The switch moves with the route.
              final track = Rect.fromLTWH(
                box.left + 664,
                box.top + 28,
                110,
                70,
              );
              c
                ..drawRect(track, Paint()..color = Colors.white)
                ..drawRRect(
                  RRect.fromRectAndRadius(
                    track.deflate(4),
                    const Radius.circular(40),
                  ),
                  Paint()
                    ..color = Color.lerp(
                      const Color(0xFFCFCBC4),
                      const Color(0xFF0077BD),
                      on,
                    )!,
                )
                ..drawCircle(
                  Offset(track.left + 35 + 40 * on, track.center.dy),
                  25,
                  Paint()..color = Colors.white,
                )
                ..restore()
                ..restore();
            }
            headline(c, 'SHARE THE RUN.', 'NOT WHERE IT STARTS.', t, 3.5);
          } else {
            final t = at - 18.4;
            wall(c, 4 + t, dim: 0.72 * out(span(t, 0, 0.5)));
            route(c, t);
            final a = out(span(t, 0.2, 0.7));
            final logo = TextPainter(
              textDirection: TextDirection.ltr,
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'BarlowCondensed',
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  fontSize: 190,
                  color: Colors.white.withValues(alpha: a),
                ),
                children: [
                  const TextSpan(text: 'run'),
                  TextSpan(
                    text: '4',
                    style: TextStyle(color: sky.withValues(alpha: a)),
                  ),
                  const TextSpan(text: 'share'),
                ],
              ),
            )..layout();
            logo.paint(
              c,
              Offset((w - logo.width) / 2, 820 + 40 * (1 - a)),
            );
            text(
              c,
              '79 templates. Your workout.',
              1060,
              46,
              alpha: a,
              family: 'Inter',
            );
            text(
              c,
              'Some templates and styles need Pro.',
              1800,
              27,
              alpha: a * 0.8,
              family: 'Inter',
            );
          }
        }

        const seconds = 21.6;
        if (env['PREVIEW_STILLS'] == '1') {
          for (final at in [
            0.0,
            1.5,
            4.0,
            7.2,
            8.15,
            9.0,
            12.0,
            15.7,
            17.6,
            20.5,
          ]) {
            final r = ui.PictureRecorder();
            frame(Canvas(r), at);
            final image = await r.endRecording().toImage(w.toInt(), h.toInt());
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('${env['PREVIEW_OUT']}/f-${at.toStringAsFixed(2).padLeft(5, '0')}.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
          }
          return;
        }
        final sink =
            File(env['PREVIEW_OUT']!).openSync(mode: FileMode.writeOnly);
        for (var f = 0; f < seconds * 30; f++) {
          final r = ui.PictureRecorder();
          frame(Canvas(r), f / 30);
          final picture = r.endRecording();
          final image = await picture.toImage(w.toInt(), h.toInt());
          final data = await image.toByteData();
          sink.writeFromSync(data!.buffer.asUint8List());
          image.dispose();
          picture.dispose();
        }
        sink.closeSync();
      });
    },
    timeout: const Timeout(Duration(minutes: 30)),
  );
}
