import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/side_panel.dart';

String colourName(AppLocalizations l10n, StickerColour colour) =>
    switch (colour) {
      StickerColour.white => l10n.colourWhite,
      StickerColour.black => l10n.colourBlack,
      StickerColour.amber => l10n.colourAmber,
      StickerColour.red => l10n.colourRed,
      StickerColour.blue => l10n.colourBlue,
      StickerColour.green => l10n.colourGreen,
    };

/// "Black 60%", "White 40%" or "Transparent".
String backgroundName(AppLocalizations l10n, double value) {
  final percent = (value.abs() * 100).round();
  if (percent == 0) return l10n.backgroundTransparent;
  return value < 0
      ? l10n.backgroundWhite(percent)
      : l10n.backgroundBlack(percent);
}

/// Title row shared by the style panels: name left, current value right.
class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.headlineSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(value, style: theme.textTheme.bodySmall?.copyWith(fontSize: 15)),
        ],
      ),
    );
  }
}

/// The design's six swatches.
class TextColourPanel extends StatelessWidget {
  const TextColourPanel({
    required this.selected,
    required this.onChoose,
    required this.onClose,
    this.route,
    this.isPro = false,
    this.onFrame,
    this.onBacking,
    super.key,
  });

  final StickerColour selected;
  final ValueChanged<StickerColour> onChoose;
  final VoidCallback onClose;

  /// Non-null for a route sticker: its frame and backing, under the
  /// colours (phase 39).
  final ExtraSticker? route;
  final bool isPro;
  final ValueChanged<RouteFrame>? onFrame;
  final ValueChanged<double>? onBacking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PanelHeader(
          title: l10n.editorTextColour,
          value: colourName(l10n, selected),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: ColourSwatches(selected: selected, onChoose: onChoose),
        ),
        if (route case final route?) ...[
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: RouteFrameControls(
              frame: route.frame,
              backing: route.backing,
              isPro: isPro,
              onFrame: (f) => onFrame?.call(f),
              onBacking: (v) => onBacking?.call(v),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PanelClose(onClose: onClose),
      ],
    );
  }
}

/// The six colours in a row.
class ColourSwatches extends StatelessWidget {
  const ColourSwatches({
    required this.selected,
    required this.onChoose,
    this.size = 54,
    super.key,
  });

  final StickerColour selected;
  final ValueChanged<StickerColour> onChoose;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ring = Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final colour in StickerColour.values)
          Semantics(
            button: true,
            selected: colour == selected,
            label: colourName(l10n, colour),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onChoose(colour),
              child: Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colour == selected ? ring : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colour.color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.neutral20,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

String surfaceName(AppLocalizations l10n, SurfaceLook look) => switch (look) {
      SurfaceLook.sticker => l10n.surfaceSticker,
      SurfaceLook.painted => l10n.surfacePainted,
      SurfaceLook.light => l10n.surfaceLight,
    };

/// "Surface": a sticker on top or paint on a wall, and the angles that lay
/// it along one. A sticker with a backing keeps that slider here.
class SurfacePanel extends StatelessWidget {
  const SurfacePanel({
    required this.surface,
    required this.isPro,
    required this.onLook,
    required this.onAngles,
    required this.onAnglesDone,
    required this.onClose,
    this.background,
    this.onBackground,
    super.key,
  });

  final StickerSurface surface;
  final bool isPro;
  final ValueChanged<SurfaceLook> onLook;

  /// While an angle is dragged, then once when it's let go.
  final ValueChanged<StickerSurface> onAngles;
  final VoidCallback onAnglesDone;
  final VoidCallback onClose;

  /// The theme sticker's backing; null for stickers without one.
  final double? background;
  final ValueChanged<double>? onBackground;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final backing = surface.look == SurfaceLook.sticker ? background : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                header: true,
                child: Text(l10n.surfaceTitle, style: text.headlineSmall),
              ),
              const SizedBox(width: AppSpacing.sm),
              ItemBadge(itemId: surfaceNewId, pro: !isPro, both: true),
              const Spacer(),
              PanelClose(onClose: onClose),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<SurfaceLook>(
            showSelectedIcon: false,
            segments: [
              for (final look in SurfaceLook.values)
                ButtonSegment(
                  value: look,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(surfaceName(l10n, look)),
                  ),
                ),
            ],
            selected: {surface.look},
            onSelectionChanged: (s) => onLook(s.single),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            switch (surface.look) {
              SurfaceLook.sticker => l10n.surfaceStickerHint,
              SurfaceLook.painted => l10n.surfacePaintedHint,
              SurfaceLook.light => l10n.surfaceLightHint,
            },
            style: text.bodySmall,
          ),
          _AngleSlider(
            label: l10n.surfaceTilt,
            value: surface.tilt,
            max: StickerSurface.maxTilt,
            onChanged: (v) => onAngles(surface.copyWith(tilt: v)),
            onDone: onAnglesDone,
          ),
          _AngleSlider(
            label: l10n.surfaceTurn,
            value: surface.turn,
            max: StickerSurface.maxTurn,
            onChanged: (v) => onAngles(surface.copyWith(turn: v)),
            onDone: onAnglesDone,
          ),
          if (backing != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(l10n.editorBackground, style: text.bodyMedium),
                ),
                Text(backgroundName(l10n, backing), style: text.bodySmall),
              ],
            ),
            BackgroundSlider(
              value: backing,
              onChanged: (v) => onBackground?.call(v),
              semanticLabel: l10n.editorBackground,
              semanticValue: backgroundName(l10n, backing),
              describe: (v) => backgroundName(l10n, v),
            ),
          ],
        ],
      ),
    );
  }
}

/// A name, a slider in whole degrees either way, and the angle.
class _AngleSlider extends StatelessWidget {
  const _AngleSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    required this.onDone,
  });

  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final VoidCallback onDone;

  static String _degrees(num v) => '${v < 0 ? '−' : ''}${v.abs().round()}°';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label, style: text.bodyMedium),
            ),
          ),
        ),
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              label: label,
              child: Slider(
                value: value.toDouble(),
                min: -max.toDouble(),
                max: max.toDouble(),
                semanticFormatterCallback: _degrees,
                onChanged: (v) => onChanged(v.round()),
                onChangeEnd: (_) => onDone(),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: ExcludeSemantics(
            child: Text(
              _degrees(value),
              style: text.bodySmall,
              textAlign: TextAlign.end,
            ),
          ),
        ),
      ],
    );
  }
}

class BackgroundSlider extends StatelessWidget {
  const BackgroundSlider({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    required this.semanticValue,
    required this.describe,
    super.key,
  });

  /// -1 (white) to 1 (black).
  final double value;
  final ValueChanged<double> onChanged;
  final String semanticLabel;
  final String semanticValue;

  /// Names a value for screen readers, e.g. "Black 60%".
  final String Function(double value) describe;

  static const _thumb = 40.0;
  static const _step = 0.1;

  double get _up => (value + _step).clamp(-1.0, 1.0);
  double get _down => (value - _step).clamp(-1.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final usable = width - _thumb;
        double valueAt(double dx) =>
            (((dx - _thumb / 2) / usable) * 2 - 1).clamp(-1.0, 1.0);
        final x = (value + 1) / 2 * usable;
        return Semantics(
          slider: true,
          label: semanticLabel,
          value: semanticValue,
          increasedValue: describe(_up),
          decreasedValue: describe(_down),
          onIncrease: () => onChanged(_up),
          onDecrease: () => onChanged(_down),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => onChanged(valueAt(d.localPosition.dx)),
            onHorizontalDragUpdate: (d) =>
                onChanged(valueAt(d.localPosition.dx)),
            child: SizedBox(
              height: _thumb + 8,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: _thumb / 2 - 14,
                    right: _thumb / 2 - 14,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox(
                        height: 26,
                        child: CustomPaint(painter: _TrackPainter()),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width / 2 - 1,
                    child: Container(
                      width: 2,
                      height: 36,
                      color: AppColors.neutral70,
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: Container(
                      width: _thumb,
                      height: _thumb,
                      decoration: BoxDecoration(
                        color: AppColors.primary50,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.neutral100, width: 4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Checkerboard (transparency) under a white → clear → black gradient.
class _TrackPainter extends CustomPainter {
  const _TrackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 6.0;
    final light = Paint()..color = const Color(0xFF6B6762);
    final dark = Paint()..color = const Color(0xFF3D3A36);
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final odd = ((x / cell).floor() + (y / cell).floor()).isOdd;
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), odd ? dark : light);
      }
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFFFFFF),
            Color(0x00FFFFFF),
            Color(0x00000000),
            Color(0xFF000000),
          ],
          stops: [0, 0.5, 0.5, 1],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_TrackPainter oldDelegate) => false;
}

String routeFrameName(AppLocalizations l10n, RouteFrame frame) =>
    switch (frame) {
      RouteFrame.none => l10n.routeFrameNone,
      RouteFrame.square => l10n.routeFrameSquare,
      RouteFrame.rounded => l10n.routeFrameRounded,
      RouteFrame.circle => l10n.routeFrameCircle,
    };

/// A route's frame and the backing inside it (phase 39). Anyone can try a
/// frame; Share asks for Pro while there's one.
class RouteFrameControls extends StatelessWidget {
  const RouteFrameControls({
    required this.frame,
    required this.backing,
    required this.isPro,
    required this.onFrame,
    required this.onBacking,
    super.key,
  });

  final RouteFrame frame;
  final double backing;
  final bool isPro;
  final ValueChanged<RouteFrame> onFrame;
  final ValueChanged<double> onBacking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(l10n.routeFrameTitle, style: text.bodySmall),
            if (!isPro) ...[
              const SizedBox(width: AppSpacing.xs),
              const ProBadge(),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SegmentedButton<RouteFrame>(
          showSelectedIcon: false,
          segments: [
            for (final f in RouteFrame.values)
              ButtonSegment(
                value: f,
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(routeFrameName(l10n, f)),
                ),
              ),
          ],
          selected: {frame},
          onSelectionChanged: (s) => onFrame(s.single),
        ),
        if (frame != RouteFrame.none) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(l10n.routeFrameBacking, style: text.bodySmall),
              ),
              Text(backgroundName(l10n, backing), style: text.bodySmall),
            ],
          ),
          BackgroundSlider(
            value: backing,
            onChanged: onBacking,
            semanticLabel: l10n.routeFrameBacking,
            semanticValue: backgroundName(l10n, backing),
            describe: (v) => backgroundName(l10n, v),
          ),
        ],
      ],
    );
  }
}
