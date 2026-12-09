import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/depth/subject_segmenter.dart';
import 'package:run4share/features/editor/photo_effect.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';

/// Title, badges and the close button, over [children].
class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.onClose,
    required this.children,
    this.badge,
    this.action,
  });

  final String title;
  final Widget? badge;
  final Widget? action;
  final VoidCallback onClose;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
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
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                        ),
                      ),
                      if (badge case final badge?) ...[
                        const SizedBox(width: AppSpacing.sm),
                        badge,
                      ],
                    ],
                  ),
                ),
                if (action case final action?) action,
                IconButton(
                  icon: const Icon(AppIcons.down),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: onClose,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      );
}

/// What to show while there's no cut-out: looking, nobody there, or it
/// couldn't look. Null once there is one.
List<Widget>? _withoutCutOut(
  BuildContext context,
  AsyncValue<ui.Image?> cutOut, {
  required VoidCallback onPaint,
  required VoidCallback onOtherPhoto,
  required VoidCallback onRetry,
}) {
  if (cutOut.value != null) return null;
  final l10n = context.l10n;
  final text = Theme.of(context).textTheme.bodyMedium;
  if (cutOut.isLoading) {
    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(l10n.depthFinding, style: text),
              ),
            ),
          ],
        ),
      ),
    ];
  }
  final message = switch (cutOut.error) {
    null => l10n.depthNotFound,
    SegmenterException(failure: SegmenterFailure.unavailable) =>
      l10n.depthUnavailable,
    _ => l10n.depthFailed,
  };
  return [
    Semantics(liveRegion: true, child: Text(message, style: text)),
    const SizedBox(height: AppSpacing.md),
    if (cutOut.hasError)
      AppButton(
        label: l10n.actionTryAgain,
        icon: AppIcons.refresh,
        onPressed: onRetry,
      )
    else
      AppButton(
        label: l10n.depthPaint,
        icon: AppIcons.brush,
        onPressed: onPaint,
      ),
    const SizedBox(height: AppSpacing.sm),
    AppButton(
      label: cutOut.hasError ? l10n.depthPaint : l10n.depthOtherPhoto,
      icon: cutOut.hasError ? AppIcons.brush : AppIcons.image,
      variant: AppButtonVariant.secondary,
      onPressed: cutOut.hasError ? onPaint : onOtherPhoto,
    ),
  ];
}

/// "Depth": every sticker on top, behind the person or weaving round them,
/// and Colour pop. Anyone can try; Share asks for Pro for more than
/// Behind you.
class DepthPanel extends StatelessWidget {
  const DepthPanel({
    required this.draft,
    required this.cutOut,
    required this.isPro,
    required this.preview,
    required this.onMode,
    required this.onColourPop,
    required this.onTouchUp,
    required this.onOtherPhoto,
    required this.onRetry,
    required this.onClose,
    super.key,
  });

  final CreationDraft draft;
  final AsyncValue<ui.Image?> cutOut;
  final bool isPro;

  /// A small picture of a draft.
  final Widget Function(CreationDraft draft) preview;
  final ValueChanged<DepthMode> onMode;
  final ValueChanged<bool> onColourPop;
  final VoidCallback onTouchUp;
  final VoidCallback onOtherPhoto;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  static const _tileHeight = 112.0;
  static const double _tileRatio = 3 / 4;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final without = _withoutCutOut(
      context,
      cutOut,
      onPaint: onTouchUp,
      onOtherPhoto: onOtherPhoto,
      onRetry: onRetry,
    );
    final effect = draft.effect;
    final hint = effect == PhotoEffect.none || effect == PhotoEffect.blackWhite
        ? l10n.depthColourPopHint
        : l10n.depthColourPopEffect(photoEffectName(l10n, effect));
    return _Panel(
      title: l10n.depthTitle,
      badge: const ItemBadge(itemId: depthNewId),
      action: without != null
          ? null
          : TextButton.icon(
              onPressed: onTouchUp,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary60,
              ),
              icon: const Icon(AppIcons.brush, size: 18),
              label: Text(l10n.depthTouchUp),
            ),
      onClose: onClose,
      children: without ??
          [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final mode in DepthMode.values)
                  Expanded(child: _tile(context, mode)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            MergeSemantics(
              child: InkWell(
                onTap: () => onColourPop(!draft.depth.colourPop),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.depthColourPop,
                                  style: text.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (!isPro) ...[
                                const SizedBox(width: AppSpacing.sm),
                                const ProBadge(),
                              ],
                            ],
                          ),
                          Text(hint, style: text.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Switch(
                      value: draft.depth.colourPop,
                      onChanged: onColourPop,
                    ),
                  ],
                ),
              ),
            ),
          ],
    );
  }

  /// [picture] larger than the tile, with the theme sticker in view: whole
  /// and small, the three look the same.
  Widget _closeUp(Widget picture) => LayoutBuilder(
        builder: (context, box) {
          final ratio = draft.format.ratio;
          final width = 1.15 * math.max(box.maxWidth, box.maxHeight * ratio);
          final y = draft.sticker?.center.dy ?? 0.5;
          return OverflowBox(
            minWidth: width,
            maxWidth: width,
            minHeight: width / ratio,
            maxHeight: width / ratio,
            alignment: Alignment(0, (y * 2 - 1).clamp(-1, 1)),
            child: picture,
          );
        },
      );

  Widget _tile(BuildContext context, DepthMode mode) {
    final l10n = context.l10n;
    final selected = draft.depthMode == mode;
    final name = switch (mode) {
      DepthMode.flat => l10n.depthFlat,
      DepthMode.behind => l10n.depthBehind,
      DepthMode.weave => l10n.depthWeave,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onMode(mode),
        child: Column(
          children: [
            Container(
              height: _tileHeight,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.thumb),
                border: Border.all(
                  color: selected ? AppColors.primary60 : Colors.transparent,
                  width: 3,
                ),
              ),
              child: AspectRatio(
                aspectRatio: _tileRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.thumb - 5),
                      child: _closeUp(preview(draft.inMode(mode))),
                    ),
                    if (mode == DepthMode.weave && !isPro)
                      const Positioned(top: 4, right: 4, child: ProBadge()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? Theme.of(context).colorScheme.onSurface
                          : null,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Layer": where the selected sticker stands to the person.
class LayerPanel extends StatelessWidget {
  const LayerPanel({
    required this.layer,
    required this.isRoute,
    required this.cutOut,
    required this.isPro,
    required this.onLayer,
    required this.onPaint,
    required this.onOtherPhoto,
    required this.onRetry,
    required this.onClose,
    super.key,
  });

  final StickerLayer layer;
  final bool isRoute;
  final AsyncValue<ui.Image?> cutOut;
  final bool isPro;
  final ValueChanged<StickerLayer> onLayer;
  final VoidCallback onPaint;
  final VoidCallback onOtherPhoto;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return _Panel(
      title: l10n.layerTitle,
      badge: isPro ? null : const ProBadge(),
      onClose: onClose,
      children: _withoutCutOut(
            context,
            cutOut,
            onPaint: onPaint,
            onOtherPhoto: onOtherPhoto,
            onRetry: onRetry,
          ) ??
          [
            SegmentedButton<StickerLayer>(
              showSelectedIcon: false,
              segments: [
                for (final (value, name) in [
                  (StickerLayer.front, l10n.layerFront),
                  (StickerLayer.through, l10n.layerThrough),
                  (StickerLayer.behind, l10n.layerBehind),
                ])
                  ButtonSegment(
                    value: value,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(name),
                    ),
                  ),
              ],
              selected: {layer},
              onSelectionChanged: (s) => onLayer(s.single),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              switch (layer) {
                StickerLayer.front => l10n.layerFrontHint,
                StickerLayer.through when isRoute => l10n.layerRouteHint,
                StickerLayer.through => l10n.layerThroughHint,
                StickerLayer.behind => l10n.layerBehindHint,
              },
              style: text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.layerNote, style: text.bodySmall),
          ],
    );
  }
}
