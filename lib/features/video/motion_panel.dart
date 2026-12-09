import 'package:flutter/foundation.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/stickers/chart_data.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';

/// What [motion] is called.
String motionLabel(AppLocalizations l10n, VideoMotion motion) =>
    switch (motion) {
      VideoMotion.countUp => l10n.videoMotionCountUp,
      VideoMotion.fadeIn => l10n.videoMotionFadeIn,
      VideoMotion.still => l10n.videoMotionStill,
    };

/// What [video] does, for the button that opens the panel; null: nothing.
String? motionName(AppLocalizations l10n, OwnVideo video) =>
    switch (video.timing.motion) {
      VideoMotion.still => video.clouds ? l10n.videoMotionClouds : null,
      final motion => motionLabel(l10n, motion),
    };

/// "Motion": how the stats come, when, and what passes in front of them.
class MotionPanel extends StatelessWidget {
  const MotionPanel({
    required this.timing,
    required this.length,
    required this.head,
    required this.newId,
    required this.isPro,
    required this.onMotion,
    required this.onAppear,
    required this.onAppearDone,
    required this.onClose,
    this.note,
    this.clouds = false,
    this.onClouds,
    super.key,
  });

  final MotionTiming timing;

  /// The whole video's.
  final Duration length;

  /// Where it's playing.
  final ValueListenable<Duration> head;
  final String newId;
  final bool isPro;

  /// Said under the choices.
  final String? note;

  /// Bright areas pass in front of the stats.
  final bool clouds;
  final ValueChanged<VideoMotion> onMotion;
  final ValueChanged<Duration> onAppear;
  final VoidCallback onAppearDone;

  /// Null: not offered.
  final void Function({required bool on})? onClouds;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                header: true,
                child: Text(l10n.videoMotion, style: text.headlineSmall),
              ),
              const SizedBox(width: AppSpacing.sm),
              ItemBadge(itemId: newId, pro: !isPro, both: true),
              const Spacer(),
              IconButton(
                icon: const Icon(AppIcons.down),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<VideoMotion>(
            showSelectedIcon: false,
            segments: [
              for (final motion in VideoMotion.values)
                ButtonSegment(
                  value: motion,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(motionLabel(l10n, motion)),
                  ),
                ),
            ],
            selected: {timing.motion},
            onSelectionChanged: (s) => onMotion(s.single),
          ),
          if (timing.motion != VideoMotion.still) ...[
            const SizedBox(height: AppSpacing.lg),
            _AppearBar(
              from: timing.from,
              latest: MotionTiming.latestStart(timing.motion, length),
              length: length,
              head: head,
              onChanged: onAppear,
              onDone: onAppearDone,
            ),
          ],
          if (note case final note?) ...[
            const SizedBox(height: AppSpacing.md),
            Text(note, style: text.bodyMedium),
          ],
          if (onClouds case final onClouds?) ...[
            const SizedBox(height: AppSpacing.md),
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.videoMotionClouds),
                subtitle: Text(l10n.videoMotionCloudsHint),
                value: clouds,
                onChanged: (on) => onClouds(on: on),
              ),
            ),
            if (clouds)
              Semantics(
                liveRegion: true,
                child: Text(l10n.videoMotionCloudsTip, style: text.bodyMedium),
              ),
          ],
        ],
      ),
    );
  }
}

/// The kept part of the clip as a bar, blue from where the stats come.
/// Dragging or tapping moves that moment, in whole seconds.
class _AppearBar extends StatelessWidget {
  const _AppearBar({
    required this.from,
    required this.latest,
    required this.length,
    required this.head,
    required this.onChanged,
    required this.onDone,
  });

  final Duration from;
  final Duration latest;
  final Duration length;
  final ValueListenable<Duration> head;
  final ValueChanged<Duration> onChanged;
  final VoidCallback onDone;

  static const _second = Duration(seconds: 1);

  String _label(AppLocalizations l10n, Duration at) =>
      l10n.videoMotionAppear(formatClock(at.inSeconds.toDouble()));

  void _step(Duration by) {
    onChanged(from + by);
    onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final later = from + _second <= latest;
    final earlier = from >= _second;
    return Semantics(
      slider: true,
      value: _label(l10n, from),
      increasedValue: later ? _label(l10n, from + _second) : null,
      decreasedValue: earlier ? _label(l10n, from - _second) : null,
      onIncrease: later ? () => _step(_second) : null,
      onDecrease: earlier ? () => _step(-_second) : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          double x(Duration at) =>
              width * at.inMicroseconds / length.inMicroseconds;
          void moveTo(Offset local) {
            final seconds =
                (local.dx / width * length.inMicroseconds / 1e6).round();
            onChanged(Duration(seconds: seconds.clamp(0, latest.inSeconds)));
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              moveTo(d.localPosition);
              onDone();
            },
            onHorizontalDragUpdate: (d) => moveTo(d.localPosition),
            onHorizontalDragEnd: (_) => onDone(),
            child: SizedBox(
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    top: 4,
                    bottom: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color:
                            Theme.of(context).colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Positioned(
                    left: x(from),
                    right: 0,
                    top: 8,
                    bottom: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primary50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  // Over the whole bar: a late start leaves no room for it.
                  Positioned.fill(
                    child: Center(
                      child: Text(
                        _label(l10n, from),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.neutral100,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),
                  ValueListenableBuilder(
                    valueListenable: head,
                    builder: (context, at, child) => Positioned(
                      left: x(at).clamp(0, width - 3),
                      top: 0,
                      bottom: 0,
                      child: child!,
                    ),
                    child: Container(
                      width: 3,
                      decoration: BoxDecoration(
                        color: AppColors.neutral100,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
