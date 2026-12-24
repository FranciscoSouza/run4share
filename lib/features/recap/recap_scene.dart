import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/l10n/l10n.dart';

/// "My last 30 days", "My December" or "My 2026".
String recapName(Recap recap, ActivityFormat format) => switch (recap.period) {
      RecapPeriod.month ||
      RecapPeriod.lastMonth =>
        format.l10n.recapMyPeriod(format.date('LLLL', recap.span.from)),
      RecapPeriod.year => format.l10n.recapMyPeriod('${recap.span.from.year}'),
      _ => format.l10n.recapMyDays(recap.period.days!),
    };

/// Six ways to show many workouts in ten seconds (prototype approved
/// 24 Dec 2026), from the user's real routes. Drawn in the scenes'
/// 360 x 640 units, for the preview, the video and the image alike.
class RecapScene {
  RecapScene(this.data, this.format);

  final RecapData data;
  final ActivityFormat format;

  static const _length = 10.0;

  /// Each route of Bloom is turned this much further than the last: they
  /// spread evenly however many there are.
  static const _golden = 2.399963;

  AppLocalizations get _l10n => format.l10n;
  List<RecapWorkout> get _all => data.workouts;

  /// The whole path of each route Bloom, Weeks and Fly-through turn.
  late final List<RecapWorkout> _withRoute = [
    for (final w in _all)
      if (w.route != null) w,
  ];

  /// How long a route takes to draw, in workouts: with many, several are
  /// drawn at once rather than each in a flash.
  late final double _overlap = math.max(1.6, _all.length * 0.4 / 7.3);

  void paint(
    Canvas canvas,
    Size size,
    double t,
    Recap recap, {
    ui.Image? photo,
    bool watermark = true,
  }) {
    if (_all.isEmpty) return;
    canvas
      ..save()
      ..scale(size.width / sceneSize.width);
    final c = SceneCanvas(canvas);
    final look = _background(c, recap, photo);
    final p = span(t, 0.3, _length - 2.4);
    final f = _Frame(
      c: c,
      look: look,
      t: t,
      onPhoto: mapColourById(recap.photoId) == null,
      // Workouts done so far.
      done: (p * 0.7 + easeInOut(p) * 0.3) * _all.length,
      count: _all.length,
      all: p >= 1,
      end: easeInOut(span(t, _length - 2.3, _length - 1.6)),
    );
    if (recap.style == RecapStyle.report) {
      _report(f, recap);
    } else {
      switch (recap.style) {
        case RecapStyle.calendar:
          _calendar(f);
        case RecapStyle.weeks:
          _weeks(f);
        case RecapStyle.flyThrough:
          _flyThrough(f);
        case RecapStyle.bloom:
          _bloom(f);
        case RecapStyle.flashback || RecapStyle.report:
          _flashback(f);
      }
      _titles(f, recap);
      _figures(f);
    }
    if (watermark) {
      final dark = recap.style == RecapStyle.report && _inverted(f);
      c.text(
        334,
        598,
        17,
        'run4share',
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.end,
        color: dark ? look.top : look.ink,
      );
    }
    canvas.restore();
  }

  MapColour _background(SceneCanvas c, Recap recap, ui.Image? photo) {
    final area = Offset.zero & sceneSize;
    void shade(List<Color> colours, [List<double>? stops]) => c.canvas.drawRect(
          area,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              area.bottomLeft,
              colours,
              stops,
            ),
        );
    if (mapColourById(recap.photoId) case final colour?) {
      shade([colour.top, colour.bottom]);
      return colour;
    }
    if (photo == null) {
      // While it loads.
      c.canvas.drawRect(area, Paint()..color = _onPhoto.top);
      return _onPhoto;
    }
    final size = Size(photo.width.toDouble(), photo.height.toDouble());
    final crop = alignedCrop(size, recap.align, zoom: recap.zoom);
    c.canvas.drawImageRect(
      photo,
      Rect.fromLTWH(
        crop.left * size.width,
        crop.top * size.height,
        crop.width * size.width,
        crop.height * size.height,
      ),
      area,
      Paint()..filterQuality = FilterQuality.medium,
    );
    // The lines and figures are thin: any photo has to stay behind them.
    shade(
      const [Color(0xA6000000), Color(0x73000000), Color(0xBF000000)],
      const [0, 0.45, 1],
    );
    return _onPhoto;
  }

  void _titles(_Frame f, Recap recap) {
    final span = data.span;
    final flash = recap.style == RecapStyle.flashback;
    f.c
      ..text(
        26,
        78,
        31,
        recapName(recap, format).toUpperCase(),
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.start,
        color: f.look.ink,
        maxWidth: flash ? 215 : 308,
      )
      ..text(
        26,
        97,
        14,
        _range(span),
        weight: FontWeight.w600,
        align: TextAlign.start,
        color: f.look.ink,
        maxWidth: 160,
      );
  }

  String _range(RecapSpan span) =>
      '${format.date('d MMM', span.from)} – ${format.date('d MMM y', span.to)}'
          .toUpperCase();

  /// Under the title, on the right, once everything is in.
  void _note(_Frame f, String text) => f.c.faded(
        f.end,
        () => f.c.text(
          334,
          97,
          15,
          text.toUpperCase(),
          align: TextAlign.end,
          color: f.look.accent,
          maxWidth: 142,
        ),
      );

  void _longestNote(_Frame f) =>
      _note(f, '${_l10n.recapLongest} ${_measure(data.longest)}');

  /// "24.1 km", or a workout's time without distances.
  String _measure(RecapWorkout w) => data.byDistance
      ? '${format.oneDecimal(w.metres / format.metresPerUnit)} '
          '${format.distanceUnit}'
      : format.duration(w.seconds);

  /// "16h 12".
  static String _hours(num seconds) {
    final minutes = seconds ~/ 60;
    return '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}';
  }

  /// The totals count with the workouts.
  void _figures(_Frame f) {
    var metres = 0.0;
    var seconds = 0.0;
    var climb = 0.0;
    for (final (i, w) in _all.indexed) {
      final part = f.all ? 1.0 : (f.done - i).clamp(0.0, 1.0);
      if (part <= 0) break;
      metres += w.metres * part;
      seconds += w.seconds * part;
      climb += w.climb * part;
    }
    final count = f.all ? _all.length : f.done.ceil();
    final c = f.c;
    final ink = f.look.ink;
    final wide = c.text(
      24,
      508,
      96,
      data.byDistance
          ? format.grouped(metres / format.metresPerUnit)
          : _hours(seconds),
      weight: FontWeight.w800,
      italic: true,
      align: TextAlign.start,
      color: ink,
      maxWidth: data.byDistance ? 258 : 310,
    );
    if (data.byDistance) {
      c.text(
        24 + wide + 8,
        508,
        34,
        format.distanceUnit.toUpperCase(),
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.start,
        color: ink,
        maxWidth: 50,
      );
    }
    final figures = [
      (format.grouped(count), _l10n.recapWorkouts(count)),
      if (data.byDistance) (_hours(seconds), _l10n.statTime),
      if (data.climb >= 1)
        (
          '+${format.grouped(_climb(climb))} ${format.elevationUnit}',
          _l10n.statElevation
        ),
    ];
    for (final (i, (value, label)) in figures.indexed) {
      final x = 26.0 + i * 107;
      c
        ..text(
          x,
          543,
          25,
          value,
          align: TextAlign.start,
          color: ink,
          maxWidth: 98,
        )
        ..text(
          x,
          558,
          13,
          label.toUpperCase(),
          weight: FontWeight.w600,
          align: TextAlign.start,
          color: ink.withValues(alpha: 0.85),
          maxWidth: 98,
        );
    }
  }

  double _climb(double metres) =>
      format.elevationUnit == 'm' ? metres : metres / 0.3048;

  /// Draws the first [part] of [line] at [at], [scale] big; the tip.
  Offset _line(
    SceneCanvas c,
    RecapLine line,
    double part,
    Offset at,
    double scale,
    Color colour,
    double width, {
    double turn = 0,
  }) {
    final (path, tip) =
        part >= 1 ? (line.whole, line.points.last) : line.upTo(part);
    c.canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn)
      ..scale(scale);
    c.stroke(path, colour, width / scale);
    c.canvas.restore();
    final (cos, sin) = (math.cos(turn), math.sin(turn));
    return at +
        Offset(tip.dx * cos - tip.dy * sin, tip.dx * sin + tip.dy * cos) *
            scale;
  }

  /// How big a route is beside the longest: a ride doesn't make the runs
  /// disappear.
  double _reach(RecapWorkout w) => math.max(
        0.3,
        math.sqrt(data.byDistance ? w.metres / data.longest.metres : 1),
      );

  void _bloom(_Frame f) {
    const middle = Offset(180, 272);
    for (final (k, w) in _withRoute.indexed) {
      final part = f.part(_index[w]!, _overlap);
      if (part <= 0) break;
      final hot = part < 1;
      final turn = k * _golden - 1.2;
      final tip = _line(
        f.c,
        w.route!.fromStart,
        part,
        middle,
        148 * _reach(w),
        hot ? f.look.accent : f.look.ink.withValues(alpha: _settled),
        hot ? 2.6 : 1.3,
        turn: turn,
      );
      if (hot) f.c.circle(tip.dx, tip.dy, 3.4, f.look.ink);
    }
    if (f.end <= 0) return;
    final k = _withRoute.indexOf(data.longest);
    if (k >= 0) {
      _line(
        f.c,
        data.longest.route!.fromStart,
        1,
        middle,
        148 * _reach(data.longest),
        f.look.accent.withValues(alpha: f.end),
        3.6,
        turn: k * _golden - 1.2,
      );
    }
    _longestNote(f);
  }

  /// Hundreds of lines on top of each other are drawn lighter.
  late final double _settled = _withRoute.length > 120 ? 0.32 : 0.5;

  late final Map<RecapWorkout, int> _index = {
    for (final (i, w) in _all.indexed) w: i,
  };

  void _calendar(_Frame f) {
    final c = f.c;
    final ink = f.look.ink;
    final days = data.span.days;
    // A year doesn't fit in weeks of seven.
    final year = days > 100;
    final columns = year ? 21 : 7;
    final offset = data.span.from.weekday - 1;
    final rows = ((offset + days) / columns).ceil();
    final cw = 308 / columns;
    final ch = math.min(year ? 16.0 : 50.0, 290 / rows);
    final top = 132 + (290 - ch * rows) / 2;
    if (!year) {
      for (final (i, letter) in format.weekdayLetters.indexed) {
        c.text(
          26 + (i + 0.5) * cw,
          top - 6,
          12,
          letter,
          weight: FontWeight.w600,
          color: ink.withValues(alpha: 0.8),
        );
      }
    }
    final byDay = <int, List<RecapWorkout>>{};
    for (final w in _all) {
      byDay.putIfAbsent(w.day, () => []).add(w);
    }
    for (var d = 0; d < days; d++) {
      final cell = offset + d;
      final at = Offset(
        26 + (cell % columns + 0.5) * cw,
        top + (cell ~/ columns + 0.5) * ch,
      );
      final today = byDay[d];
      final first = today?.first;
      final part = first == null ? 0.0 : f.part(_index[first]!, _overlap);
      if (today == null || part <= 0) {
        c.circle(at.dx, at.dy, year ? 0.9 : 1.5, ink.withValues(alpha: 0.32));
        continue;
      }
      // Two on one day: the longer one is shown, both are counted.
      final w = today.reduce(
        (a, b) => (b.route != null && a.route == null) ||
                ((b.route == null) == (a.route == null) &&
                    data.measure(b) > data.measure(a))
            ? b
            : a,
      );
      final best = f.end > 0 && today.contains(data.longest);
      if (best) {
        c.rect(
          at.dx - cw / 2 + 1,
          at.dy - ch / 2 + 1,
          cw - 2,
          ch - 2,
          f.look.accent.withValues(alpha: f.end),
          r: year ? 3 : 6,
        );
      }
      final hot = part < 1;
      final colour = best
          ? (f.look.accent.computeLuminance() > 0.35
              ? const Color(0xFF0D0C0A)
              : Colors.white)
          : hot
              ? f.look.accent
              : ink;
      final side = math.min(cw, ch);
      if (w.route case final route?) {
        _line(
          c,
          route.centred,
          part,
          at,
          side * 0.78,
          colour,
          side > 30 ? 1.9 : (year ? 1 : 1.5),
        );
      } else {
        final r = side > 30 ? 6.0 : (year ? 2.6 : 4.5);
        c.circle(at.dx, at.dy, r * easeOut(part), colour);
      }
    }
    if (f.end > 0) _longestNote(f);
  }

  void _weeks(_Frame f) {
    final c = f.c;
    final groups = data.groups;
    final columns = groups > 9 ? 4 : 3;
    final cw = 312 / columns;
    final ch = 306 / (groups / columns).ceil();
    final radius = math.min<double>(48, math.min(cw / 2 - 6, ch / 2 - 9));
    final totals = List<double>.filled(groups, 0);
    for (final w in _all) {
      totals[data.groupOf(w)] += w.metres;
    }
    final best = totals.indexOf(totals.reduce(math.max));
    final now = List<double>.filled(groups, 0);
    final inGroup = List.filled(groups, 0);
    Offset place(int group) => Offset(
          24 + (group % columns + 0.5) * cw,
          118 + (group ~/ columns + 0.5) * ch - 5,
        );
    var k = 0;
    for (final (i, w) in _all.indexed) {
      final part = f.part(i, _overlap);
      if (part <= 0) break;
      final group = data.groupOf(w);
      now[group] += w.metres * (f.all ? 1 : (f.done - i).clamp(0.0, 1.0));
      final route = w.route;
      if (route == null) continue;
      final hot = part < 1;
      final lit = group == best && f.end > 0;
      final small = inGroup[group]++ * _golden - 1.2;
      final big = k++ * _golden - 1.2;
      final tip = _line(
        c,
        route.fromStart,
        part,
        Offset.lerp(place(group), const Offset(180, 272), f.end)!,
        lerp(radius, 148, f.end) * _reach(w),
        hot
            ? f.look.accent
            : lit
                ? Color.lerp(f.look.ink, f.look.accent, f.end)!
                : f.look.ink.withValues(alpha: lerp(0.85, _settled, f.end)),
        hot ? 2.2 : (lit ? 1.2 + 1.2 * f.end : 1.2),
        turn: lerp(small, big, f.end),
      );
      if (hot) c.circle(tip.dx, tip.dy, 2.6, f.look.ink);
    }
    if (f.end < 1) {
      for (var g = 0; g < groups; g++) {
        final any = now[g] > 0;
        final distance = any
            ? '${format.grouped(now[g] / format.metresPerUnit)} '
                '${format.distanceUnit}'
            : '–';
        final month = DateTime.utc(
          data.span.from.year,
          data.span.from.month + g,
        );
        c.text(
          place(g).dx,
          118 + (g ~/ columns + 1) * ch - 1,
          13,
          data.byMonth
              ? '${format.date('LLL', month).toUpperCase()}  $distance'
              : distance,
          weight: FontWeight.w600,
          color: f.look.ink.withValues(alpha: (any ? 1 : 0.5) * (1 - f.end)),
          maxWidth: cw - 6,
        );
      }
    }
    if (f.end > 0) {
      final most = format.grouped(totals[best] / format.metresPerUnit);
      _note(
        f,
        '${data.byMonth ? _l10n.recapBestMonth : _l10n.recapBestWeek} '
        '$most ${format.distanceUnit}',
      );
    }
  }

  /// Close to the lines, slowly pulling back.
  void _flyThrough(_Frame f) {
    final near = 1 - easeInOut(span(f.t, 0, _length - 1.6));
    final reach = 215 + 640 * near * near;
    final middle = Offset(
      180 + math.sin(f.t * 0.7) * 70 * near,
      275 + math.cos(f.t * 0.9) * 60 * near,
    );
    for (final (k, w) in _withRoute.indexed) {
      final part = f.part(_index[w]!, _overlap * 1.5);
      if (part <= 0) break;
      final hot = part < 1;
      // Some lines nearer than others.
      final depth = (k * 7 % 5) / 4;
      final tip = _line(
        f.c,
        w.route!.fromStart,
        part,
        middle,
        reach * math.max(0.35, _reach(w)),
        hot
            ? f.look.accent
            : f.look.ink.withValues(
                alpha: (0.3 + 0.45 * depth) * (_settled / 0.5),
              ),
        (hot ? 3 : 1 + depth) * (1 + 2 * near),
        turn: k * _golden - 1.2 - 0.5 * near,
      );
      if (hot) f.c.circle(tip.dx, tip.dy, 3 + 4 * near, f.look.ink);
    }
    // The lines fade where the title and the figures are.
    void fade(double from, double to, Color colour, double solid) =>
        f.c.canvas.drawRect(
          Rect.fromLTRB(0, math.min(from, to), 360, math.max(from, to)),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, from),
              Offset(0, to),
              [
                colour.withValues(alpha: 0),
                colour.withValues(alpha: f.onPhoto ? 0.7 : 0.95),
                colour.withValues(alpha: f.onPhoto ? 0.7 : 1),
              ],
              [0, solid, 1],
            ),
        );
    fade(150, 0, f.look.top, 0.4);
    fade(370, 640, f.look.bottom, 0.32);
  }

  /// Large routes one after another, at most a few a second (more would
  /// flicker): with many workouts the longest of each group is shown. A
  /// bar for every workout builds up under them.
  void _flashback(_Frame f) {
    final c = f.c;
    final n = _all.length;
    final group = (n / 26).ceil();
    final turns = (n / group).ceil();
    RecapWorkout of(int turn) => _all
        .skip(turn * group)
        .take(group)
        .reduce((a, b) => data.measure(b) > data.measure(a) ? b : a);
    const middle = Offset(180, 235);
    final at = f.done / group;
    final now = math.min(turns - 1, at.floor());
    if (f.all) {
      _large(f, data.longest, 1, middle);
    } else {
      for (var turn = math.max(0, now - 3); turn <= now; turn++) {
        final age = at - turn;
        if (turn == now) {
          _large(f, of(turn), math.min(1, age * 1.7), middle);
        } else if (of(turn).route case final route?) {
          final left = (1 - (age - 1) / 2.2).clamp(0.0, 1.0);
          if (left <= 0) continue;
          _line(
            c,
            route.centred,
            1,
            middle,
            196,
            f.look.ink.withValues(alpha: left * 0.45),
            2,
          );
        }
      }
    }
    final shown = f.all ? data.longest : of(now);
    c
      ..text(
        334,
        72,
        17,
        format.date('d MMM', shown.start).toUpperCase(),
        align: TextAlign.end,
        color: f.look.ink,
        maxWidth: 90,
      )
      ..text(
        334,
        97,
        22,
        _measure(shown).toUpperCase(),
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.end,
        color: f.look.accent,
        maxWidth: 120,
      );
    final w = 308 / n;
    final most = data.measure(data.longest);
    for (final (i, workout) in _all.indexed) {
      final x = 26 + i * w + w * 0.12;
      final part = f.part(i, 1);
      if (part <= 0) {
        c.rect(x, 412, w * 0.76, 2, f.look.ink.withValues(alpha: 0.28));
        continue;
      }
      final h = math.max(3, data.measure(workout) / most * 56) * part;
      c.rect(
        x,
        414 - h,
        w * 0.76,
        h,
        workout == shown ? f.look.accent : f.look.ink,
      );
    }
  }

  /// One route filling the picture, or a ring for a workout without.
  void _large(_Frame f, RecapWorkout w, double part, Offset middle) {
    if (w.route case final route?) {
      final tip = _line(
        f.c,
        route.centred,
        part,
        middle,
        196,
        f.look.accent,
        5,
      );
      if (part < 1) f.c.circle(tip.dx, tip.dy, 5.5, f.look.ink);
    } else {
      _ring(f.c, middle, 62, part, f.look.accent, 5);
    }
  }

  static void _ring(
    SceneCanvas c,
    Offset middle,
    double r,
    double part,
    Color colour,
    double width,
  ) =>
      c.stroke(
        Path()
          ..addArc(
            Rect.fromCircle(center: middle, radius: r),
            -math.pi / 2,
            tau * part.clamp(0.001, 0.9999),
          ),
        colour,
        width,
      );

  static const _pages = [0.0, 1.7, 3.9, 6.0, 7.9];

  static int _page(double t) => _pages.lastIndexWhere((from) => t >= from);

  /// Two pages swap the colours; not on a photo, which would be covered.
  static bool _inverted(_Frame f) =>
      !f.onPhoto && (_page(f.t) == 1 || _page(f.t) == 3);

  void _report(_Frame f, Recap recap) {
    final c = f.c;
    final look = f.look;
    final page = math.max(0, _page(f.t));
    final u = f.t - _pages[page];
    final swapped = _inverted(f);
    if (swapped) c.rect(0, 0, 360, 640, look.ink);
    final ink = swapped ? look.top : look.ink;
    double shown(double after) => easeInOut(span(u, after, after + 0.45));
    void say(
      String text,
      double y,
      double size, {
      double after = 0,
      Color? colour,
      bool strong = true,
    }) {
      final s = shown(after);
      c.faded(
        s,
        () => c.text(
          26,
          y + 18 * (1 - s),
          size,
          text,
          weight: strong ? FontWeight.w800 : FontWeight.w700,
          italic: strong,
          align: TextAlign.start,
          color: colour ?? ink,
          maxWidth: 308,
        ),
      );
    }

    final grow = easeInOut(span(u, 0, 1.2));
    switch (page) {
      case 0:
        final days = recap.period.days;
        say(recapName(recap, format).toUpperCase(), 250, 64);
        say(
          days != null
              ? '$days'
              : recap.period == RecapPeriod.year
                  ? '${data.span.from.year}'
                  : format.date('LLL', data.span.from).toUpperCase(),
          430,
          220,
          after: 0.1,
          colour: look.accent,
        );
        say(_range(data.span), 470, 22, after: 0.3, strong: false);
      case 1:
        final sport = data.onlySport?.name ?? 'other';
        say(
          (data.byDistance ? _l10n.recapMoved(sport) : _l10n.recapTrained)
              .toUpperCase(),
          215,
          44,
        );
        if (data.byDistance) {
          final total = data.metres / format.metresPerUnit;
          say(format.grouped(total * grow), 345, 150, after: 0.05);
          say(format.distanceUnit.toUpperCase(), 392, 52, after: 0.1);
          final marathons = data.metres / 42195;
          if (marathons >= 2) {
            say(
              _l10n.recapMarathons(format.oneDecimal(marathons)),
              450,
              28,
              after: 0.6,
              strong: false,
            );
          }
        } else {
          say(_hours(data.seconds * grow), 345, 150, after: 0.05);
        }
      case 2:
        final best = data.favouriteWeekday;
        // 1 Jan 2024 was a Monday.
        final name = format.date('EEEE', DateTime.utc(2024, 1, 1 + best));
        say(_l10n.recapFavouriteDay.toUpperCase(), 170, 38);
        say(name.toUpperCase(), 246, 76, after: 0.15, colour: look.accent);
        final most = data.byWeekday[best];
        for (final (i, count) in data.byWeekday.indexed) {
          final h = count /
              most *
              180 *
              easeInOut(span(u, 0.25 + i * 0.05, 0.85 + i * 0.05));
          final x = 26.0 + i * 45;
          c
            ..rect(
              x,
              500 - math.max(2, h),
              36,
              math.max(2, h),
              i == best ? look.accent : ink.withValues(alpha: 0.7),
            )
            ..text(x + 18, 522, 18, format.weekdayLetters[i], color: ink);
          if (h > 1) c.text(x + 18, 494 - h, 18, '$count', color: ink);
        }
      case 3:
        final w = data.longest;
        final colour = swapped ? look.top : look.accent;
        say(_l10n.recapMyLongest.toUpperCase(), 130, 46);
        if (w.route case final route?) {
          _line(
            c,
            route.centred,
            grow,
            const Offset(180, 285),
            230,
            colour,
            5,
          );
        } else {
          _ring(c, const Offset(180, 285), 90, grow, colour, 12);
        }
        say(_measure(w).toUpperCase(), 505, 96, after: 0.2);
        say(
          format.date('d MMM', w.start).toUpperCase(),
          535,
          24,
          after: 0.3,
          strong: false,
        );
      default:
        say(recapName(recap, format).toUpperCase(), 130, 64);
        final weeks = data.span.days / 7;
        final rows = [
          (
            format.grouped(_all.length),
            _l10n.recapWorkouts(_all.length),
          ),
          if (data.byDistance)
            (
              '${format.grouped(data.metres / format.metresPerUnit)} '
                  '${format.distanceUnit}',
              _l10n.statDistance,
            ),
          (_hours(data.seconds), _l10n.statTime),
          if (data.climb >= 1)
            (
              '+${format.grouped(_climb(data.climb))} ${format.elevationUnit}',
              _l10n.statElevation,
            ),
          // Under a week it says nothing.
          if (weeks >= 1)
            (
              format.oneDecimal(_all.length / weeks),
              _l10n.recapPerWeek,
            ),
        ];
        for (final (i, (value, label)) in rows.indexed) {
          final y = 205.0 + i * 72;
          final after = 0.1 + i * 0.09;
          say(
            value,
            y,
            58,
            after: after,
            colour: i == 1 ? look.accent : null,
          );
          c
            ..faded(
              shown(after),
              () => c.text(
                334,
                y,
                20,
                label,
                weight: FontWeight.w600,
                align: TextAlign.end,
                color: ink,
                maxWidth: 125,
              ),
            )
            ..rect(
              26,
              y + 14,
              308,
              1,
              ink.withValues(alpha: 0.3 * shown(after)),
            );
        }
    }
  }
}

/// One moment of a recap.
class _Frame {
  const _Frame({
    required this.c,
    required this.look,
    required this.t,
    required this.onPhoto,
    required this.done,
    required this.count,
    required this.all,
    required this.end,
  });

  final SceneCanvas c;
  final MapColour look;

  /// Seconds.
  final double t;
  final bool onPhoto;

  /// Workouts done so far.
  final double done;

  /// Out of how many.
  final int count;
  final bool all;

  /// The last moment coming in, 0 to 1.
  final double end;

  /// How much of workout [i] is drawn when drawing one takes as long as
  /// [overlap] of them.
  double part(int i, double overlap) => all
      ? 1
      // The last one is whole when the counting ends.
      : ((done * (count - 1 + overlap) / count - i) / overlap).clamp(0.0, 1.0);
}

const _onPhoto = MapColour(
  'photo',
  swatch: Colors.black,
  top: Color(0xFF12110F),
  bottom: Color(0xFF12110F),
  ink: Colors.white,
  accent: Color(0xFFFFC27A),
);
