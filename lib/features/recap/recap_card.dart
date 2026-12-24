import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_band.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_view.dart';
import 'package:run4share/features/remote/remote_flags.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';

/// Opens a new recap: the free month, on the colour [photoId].
void openRecap(BuildContext context, WidgetRef ref, {String? photoId}) {
  ref.read(recapProvider.notifier).recap = Recap(
    until: ref.read(clockProvider)(),
    period: ref.readRecapMonth().period,
    photoId: photoId ?? mapColours.first.photoId,
  );
  unawaited(context.push(AppRoutes.recap));
}

/// "More than one workout", on Create. Nothing while recaps are off.
class RecapCard extends ConsumerWidget {
  const RecapCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(recapEnabledProvider)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colour = mapColours.first;
    final month = ref.recapMonth();
    void open([MapColour? on]) {
      ref.track(AnalyticsEvent.createChoice, {'kind': 'recap'});
      openRecap(context, ref, photoId: on?.photoId);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.recapMore, style: theme.textTheme.headlineSmall),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (month.enough && month.complete)
            _MonthCard(data: month.data, onTap: open)
          else
            Semantics(
              button: true,
              child: Material(
                color: theme.colorScheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: open,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(AppRadius.thumb),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [colour.top, colour.bottom],
                            ),
                          ),
                          child: Icon(
                            AppIcons.calendar,
                            color: colour.ink,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      l10n.recapTitle,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  const ItemBadge(itemId: recapNewId),
                                ],
                              ),
                              Text(
                                l10n.recapHint,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(AppIcons.right, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// This month playing: its routes fly past while the figures count up
/// (Francisco, 24 Dec 2026: something that catches the eye).
class _MonthCard extends ConsumerWidget {
  const _MonthCard({required this.data, required this.onTap});

  final RecapData data;
  final void Function(MapColour) onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colour = mapColours.last;
    final format = mapFormat(context, ref.watch(unitsProvider));
    final title = l10n.recapYourPeriod(format.date('LLLL', data.span.from));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Semantics(
          button: true,
          label: '${l10n.recapTitle}. $title, ${recapTotal(data, format)}. '
              '${l10n.recapHint}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => onTap(colour),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: AspectRatio(
                aspectRatio: _MonthPainter.area.aspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LoopClock(
                      length: recapLength,
                      still: recapStill,
                      builder: (context, moment) => RepaintBoundary(
                        child: CustomPaint(
                          painter: _MonthPainter(
                            data: data,
                            title: title.toUpperCase(),
                            workouts: l10n.recapWorkouts,
                            format: format,
                            colour: colour,
                            moment: moment,
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: AppSpacing.md,
                      right: AppSpacing.md,
                      child: ItemBadge(itemId: recapNewId),
                    ),
                    Positioned(
                      left: AppSpacing.lg,
                      right: AppSpacing.lg,
                      bottom: AppSpacing.md,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: colour.ink,
                            shape: const StadiumBorder(),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.sm,
                            ),
                            child: Text(
                              l10n.recapMake,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textScaler: MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.2),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(color: colour.bottom),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthPainter extends CustomPainter {
  _MonthPainter({
    required this.data,
    required this.title,
    required this.workouts,
    required this.format,
    required this.colour,
    required this.moment,
  })  : _routes = [
          for (final w in data.workouts)
            if (w.route != null) w,
        ],
        super(repaint: moment);

  static const area = Size(358, 216);

  final RecapData data;
  final String title;

  /// "workouts" after that many.
  final String Function(int) workouts;
  final ActivityFormat format;
  final MapColour colour;
  final ValueListenable<Duration> moment;
  final List<RecapWorkout> _routes;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / area.width);
    final c = SceneCanvas(canvas);
    final t = moment.value.inMicroseconds / 1e6;
    final done = span(t, 0.2, 6.8);
    canvas.drawRect(
      Offset.zero & area,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          area.bottomRight(Offset.zero),
          [Color.lerp(colour.top, Colors.white, 0.08)!, colour.bottom],
        ),
    );
    if (_routes.isEmpty) {
      _dots(c, done);
    } else {
      _fly(c, t, done);
    }
    // The figures stay readable over the lines.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, 235, area.height),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(235, 0),
          [
            colour.top.withValues(alpha: 0.9),
            colour.top.withValues(alpha: 0.65),
            colour.top.withValues(alpha: 0),
          ],
          const [0, 0.55, 1],
        ),
    );
    var metres = 0.0;
    var seconds = 0.0;
    final counted = done * data.workouts.length;
    for (final (i, w) in data.workouts.indexed) {
      final part = (counted - i).clamp(0.0, 1.0);
      metres += w.metres * part;
      seconds += w.seconds * part;
    }
    c.text(
      18,
      42,
      32,
      title,
      weight: FontWeight.w800,
      italic: true,
      align: TextAlign.start,
      color: colour.ink,
      maxWidth: 250,
    );
    final big = data.byDistance
        ? format.grouped(metres / format.metresPerUnit)
        : format.duration(seconds.round());
    final wide = c.text(
      16,
      118,
      data.byDistance ? 84 : 64,
      big,
      weight: FontWeight.w800,
      italic: true,
      align: TextAlign.start,
      color: colour.ink,
      maxWidth: 210,
    );
    if (data.byDistance) {
      c.text(
        24 + wide,
        118,
        28,
        format.distanceUnit.toUpperCase(),
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.start,
        color: colour.ink,
      );
    }
    final n = math.max(1, counted.ceil());
    c.text(
      18,
      144,
      19,
      '$n ${workouts(n)}',
      weight: FontWeight.w600,
      align: TextAlign.start,
      color: colour.ink,
      maxWidth: 200,
    );
    canvas.restore();
  }

  /// Close to the lines, pulling back, as in Fly-through.
  void _fly(SceneCanvas c, double t, double done) {
    final near = 1 - easeInOut(span(t, 0, 8));
    final reach = 98 + 330 * near * near;
    final middle = Offset(
      252 + math.sin(t * 0.7) * 34 * near,
      108 + math.cos(t * 0.9) * 26 * near,
    );
    final farthest = _routes.map((w) => w.metres).reduce(math.max);
    for (final (k, w) in _routes.indexed) {
      final part =
          done >= 1 ? 1.0 : ((done * _routes.length - k) / 2.4).clamp(0.0, 1.0);
      if (part <= 0) break;
      final hot = part < 1;
      final best = done >= 1 && _routes.length > 1 && w.metres == farthest;
      final size = reach *
          math.max(
            0.35,
            farthest <= 0 ? 1 : math.sqrt(w.metres / farthest),
          );
      final line = w.route!.fromStart;
      final (path, tip) = line.upTo(part);
      final turn = k * 2.399963 - 1.2 - 0.5 * near;
      c.canvas
        ..save()
        ..translate(middle.dx, middle.dy)
        ..rotate(turn)
        ..scale(size);
      c.stroke(
        path,
        hot || best
            ? colour.accent
            : colour.ink.withValues(alpha: 0.35 + 0.4 * ((k * 7 % 5) / 4)),
        (hot || best ? 2.6 : 1.3) * (1 + 1.6 * near) / size,
      );
      if (hot) {
        c.circle(tip.dx, tip.dy, (3 + 3 * near) / size, colour.ink);
      }
      c.canvas.restore();
    }
  }

  /// No routes: a dot a day, the ones trained lit.
  void _dots(SceneCanvas c, double done) {
    final trained = {for (final w in data.workouts) w.day};
    final days = data.span.days;
    final first = data.span.from.weekday - 1;
    for (var d = 0; d < days; d++) {
      final at = Offset(
        212 + (first + d) % 7 * 20,
        66 + (first + d) ~/ 7 * 22,
      );
      final lit =
          trained.contains(d) ? (done * (days + 2) - d).clamp(0.0, 1.0) : 0.0;
      c.circle(
        at.dx,
        at.dy,
        1.8 + 5 * easeOut(lit),
        lit > 0 ? colour.accent : colour.ink.withValues(alpha: 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(_MonthPainter old) =>
      old.data != data || old.title != title || old.moment != moment;
}
