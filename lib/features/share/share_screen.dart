import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/depth/cut_out.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/sticker_view.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/rate/rate_prompt.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/rail_done.dart';
import 'package:run4share/features/share/share_action_button.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/share/strava_frame.dart';
import 'package:run4share/features/share/strava_steps_sheet.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/checkerboard.dart';
import 'package:run4share/shared/widgets/logo.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// Width of exported images: Instagram's 1080 for every format.
const exportWidth = 1080;

/// Longest side of the photo loaded for export: enough for a 1080-wide
/// crop of most of the frame.
const exportPhotoMaxSide = 3072;

enum _Action { save, instagram, strava, more, copy }

/// Copied before Instagram Stories opens, to paste into the story
/// (phase 27: no Meta integration, so the share sheet takes the image
/// and the person pastes the tag).
const storyHashtag = '#run4share';

/// Last step: preview, sticker-only and watermark options, then save to
/// Photos or share. Every export is kept in My Creations.
class ShareScreen extends ConsumerStatefulWidget {
  const ShareScreen({super.key});

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  final GlobalKey _boundary = GlobalKey();
  Future<Uint8List?>? _photo;
  bool _stickerOnly = false;
  _Action? _busy;

  /// The creation made for each variant, so saving then sharing the same
  /// image doesn't add it twice.
  final _creations = <bool, int>{};

  @override
  void initState() {
    super.initState();
    final draft = ref.read(creationDraftProvider);
    if (draft != null) {
      _photo = ref
          .read(photoLibraryProvider)
          .preview(draft.photoId, maxSide: exportPhotoMaxSide)
          .then((bytes) async {
        // Decoded before any export, so the image is never blank.
        if (bytes != null && mounted) {
          await precacheImage(MemoryImage(bytes), context);
        }
        return bytes;
      });
    }
  }

  Future<({Uint8List png, int width, int height})> _render() async {
    final boundary =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(
      pixelRatio: exportWidth / boundary.size.width,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final result = (
      png: data!.buffer.asUint8List(),
      width: image.width,
      height: image.height,
    );
    image.dispose();
    return result;
  }

  /// Renders the image and keeps it in My Creations (once per variant).
  Future<({Uint8List png, int creationId})> _export(
    CreationDraft draft,
    String activityName,
  ) async {
    final rendered = await _render();
    final existing = _creations[_stickerOnly];
    if (existing != null) return (png: rendered.png, creationId: existing);
    final id = await ref.read(creationRepositoryProvider).add(
          png: rendered.png,
          width: rendered.width,
          height: rendered.height,
          draft: draft,
          activityName: activityName,
          stickerOnly: _stickerOnly,
          now: ref.read(clockProvider)(),
        );
    _creations[_stickerOnly] = id;
    return (png: rendered.png, creationId: id);
  }

  Future<void> _run(
    _Action action,
    CreationDraft draft,
    String activityName, {
    String? stravaId,
  }) async {
    if (_busy != null) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(shareActionsProvider);
    final repo = ref.read(creationRepositoryProvider);
    setState(() => _busy = action);
    try {
      final exported = await _export(draft, activityName);
      ref.track(AnalyticsEvent.export, {
        'action': action.name,
        'mode': _stickerOnly ? 'sticker' : 'full',
        'format': draft.format.name,
        'theme_id': draft.themeId,
        'extras_count': draft.extras.length,
        'effect': draft.effect.name,
      });
      switch (action) {
        case _Action.save:
          await actions.saveToPhotos(
            exported.png,
            name: 'run4share-${exported.creationId}',
          );
          await ref.read(ratePromptProvider).recordSave();
          if (mounted) {
            unawaited(context.push(AppRoutes.saved(exported.creationId)));
          }
        case _Action.instagram || _Action.more:
          final creation = await repo.watchById(exported.creationId).first;
          if (creation == null) return;
          if (action == _Action.instagram) {
            await actions.copyText(storyHashtag);
            // Said before the sheet opens, so it's known in the story.
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(l10n.shareHashtagCopied(storyHashtag))),
              );
          }
          await actions.shareFile((await repo.file(creation)).path);
          if (action == _Action.more) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.shareKept)));
          }
        case _Action.strava:
          // Saved first: Strava's API can't attach photos, so the person
          // adds it from Photos in the activity we open (phase 40). A
          // story gets a 4:5 copy, which Strava shows whole.
          await actions.saveToPhotos(
            draft.format == ShareFormat.story
                ? await stravaFrame(exported.png)
                : exported.png,
            name: 'run4share-${exported.creationId}-strava',
          );
          await ref.read(ratePromptProvider).recordSave();
          if (!mounted) return;
          await continueToStrava(
            context,
            ref,
            activityName: activityName,
            stravaId: stravaId!,
            say: (text) => messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(text))),
          );
        case _Action.copy:
          final copied = await actions.copyImage(exported.png);
          if (!copied) {
            ref.track(AnalyticsEvent.exportFailed, {'reason': 'copy'});
          }
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  copied ? l10n.shareCopied : l10n.shareCopyFailed,
                ),
              ),
            );
      }
    } on SaveException catch (e) {
      ref.track(AnalyticsEvent.exportFailed, {'reason': e.failure.name});
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              e.failure == SaveFailure.noAccess
                  ? l10n.shareSaveNoAccess
                  : l10n.shareSaveFailed,
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(creationDraftProvider);
    final activity = draft == null
        ? null
        : ref.watch(activityByIdProvider(draft.activityId)).value;
    final data = activity == null
        ? null
        : stickerDataFor(
            activity,
            ActivityFormat(
              l10n: l10n,
              locale: Localizations.localeOf(context).toString(),
              units: ref.watch(unitsProvider),
            ),
          );
    final theme = draft == null ? null : themeById(draft.themeId);
    final isPro = ref.watch(isProProvider);
    final stravaId = activity?.source == ActivitySource.strava
        ? activity?.sourceId
        : null;
    final facts = draft == null
        ? null
        : ref.watch(stickerFactsProvider(draft.activityId));
    final cutOut =
        draft != null && draft.usesDepth ? watchCutOut(ref, draft) : null;

    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) {
          return BarOrRail(
            title: l10n.actionShare,
            body: draft == null || data == null || theme == null
                ? const StageLoading()
                : FutureBuilder<Uint8List?>(
                    future: _photo,
                    builder: (context, snapshot) {
                      final bytes = snapshot.data;
                      final ready =
                          snapshot.connectionState == ConnectionState.done &&
                              bytes != null &&
                              // Not without the person in front.
                              !(cutOut?.isLoading ?? false);
                      final preview = !ready
                          ? const CircularProgressIndicator()
                          : _stickerOnly
                              ? _StickerOnlyPreview(
                                  boundary: _boundary,
                                  theme: theme,
                                  data: data,
                                  style: draft.style,
                                  watermark: !isPro,
                                )
                              : _ImagePreview(
                                  boundary: _boundary,
                                  draft: draft,
                                  bytes: bytes,
                                  theme: theme,
                                  data: data,
                                  watermark: !isPro,
                                  facts: facts!,
                                  cutOut: cutOut?.value,
                                );
                      final options = _Options(
                        isPro: isPro,
                        stickerOnly: _stickerOnly,
                        onStickerOnly: (value) =>
                            setState(() => _stickerOnly = value),
                      );
                      final actions = [
                        (_Action.save, AppIcons.download, l10n.shareSave),
                        (
                          _Action.instagram,
                          AppIcons.story,
                          l10n.shareInstagram,
                        ),
                        // Strava activities only: the others have no
                        // Strava post. Not for the sticker alone.
                        if (stravaId != null && !_stickerOnly)
                          (_Action.strava, AppIcons.upload, l10n.shareStrava),
                        // The sticker alone can be pasted straight into a
                        // story.
                        if (_stickerOnly)
                          (_Action.copy, AppIcons.copy, l10n.shareCopy),
                        (_Action.more, AppIcons.moreHorizontal, l10n.shareMore),
                      ];
                      VoidCallback? tap(_Action action) => ready
                          ? () => _run(
                                action,
                                draft,
                                activity!.name,
                                stravaId: stravaId,
                              )
                          : null;
                      final icons = Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          for (final (action, icon, label) in actions)
                            Expanded(
                              child: ShareActionButton(
                                icon: icon,
                                label: label,
                                primary: action == _Action.save,
                                busy: _busy == action,
                                badge: action == _Action.strava
                                    ? const ItemBadge(itemId: stravaShareNewId)
                                    : null,
                                onTap: tap(action),
                              ),
                            ),
                        ],
                      );
                      final shape = context.windowShape;
                      if (shape.hasRail) {
                        return StagePage(
                          stage: preview,
                          title: l10n.actionShare,
                          subtitle: '${activity!.name} · '
                              '${draft.format.width}:${draft.format.height}',
                          controls: [options],
                          footer: !shape.isWide
                              ? icons
                              : Column(
                                  children: [
                                    for (final (action, icon, label) in actions)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: AppSpacing.sm,
                                        ),
                                        child: AppButton(
                                          label: label,
                                          icon: icon,
                                          variant: action == _Action.save
                                              ? AppButtonVariant.primary
                                              : AppButtonVariant.secondary,
                                          onPressed: _busy == null
                                              ? tap(action)
                                              : null,
                                        ),
                                      ),
                                  ],
                                ),
                          railBottom: [
                            RailDone(
                              enabled: _creations.isNotEmpty && _busy == null,
                            ),
                          ],
                        );
                      }
                      return SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xxl * 2,
                                  vertical: AppSpacing.lg,
                                ),
                                child: Center(
                                  child: preview,
                                ),
                              ),
                            ),
                            options,
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.lg,
                              ),
                              child: icons,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}

/// The full image, inside the repaint boundary that is exported.
class _ImagePreview extends StatelessWidget {
  const _ImagePreview({
    required this.boundary,
    required this.draft,
    required this.bytes,
    required this.theme,
    required this.data,
    required this.watermark,
    required this.facts,
    required this.cutOut,
  });

  final bool watermark;

  /// What the extra stickers draw from.
  final StickerFacts facts;

  /// The person in the photo, when a sticker stands behind them.
  final ui.Image? cutOut;

  final GlobalKey boundary;
  final CreationDraft draft;
  final Uint8List bytes;
  final StickerTheme theme;
  final StickerData data;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 30),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: RepaintBoundary(
          key: boundary,
          child: StoryCanvas(
            format: draft.format,
            background: CroppedPhoto(
              bytes: bytes,
              crop: draft.crop,
              aspectRatio: draft.format.ratio,
            ),
            theme: theme,
            data: data,
            placement: draft.sticker,
            style: draft.style,
            effect: draft.effect,
            cutOut: cutOut,
            colourPop: draft.depth.colourPop,
            extras: extraItems(draft, facts),
            watermark: watermark,
          ),
        ),
      ),
    );
  }
}

/// The sticker alone on a checkerboard (meaning transparent); only the
/// sticker and its small mark are inside the exported boundary.
class _StickerOnlyPreview extends StatelessWidget {
  const _StickerOnlyPreview({
    required this.boundary,
    required this.theme,
    required this.data,
    required this.style,
    required this.watermark,
  });

  final bool watermark;

  final GlobalKey boundary;
  final StickerTheme theme;
  final StickerData data;
  final StickerStyle style;

  @override
  Widget build(BuildContext context) {
    final colour = (style.colour ?? theme.colour).color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.thumb),
      child: CustomPaint(
        painter: const Checkerboard(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: RepaintBoundary(
            key: boundary,
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StickerView(theme: theme, data: data, style: style),
                  if (watermark) ...[
                    const SizedBox(height: 24),
                    AppLogo(fontSize: 40, color: colour, fourColor: colour),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Options extends ConsumerWidget {
  const _Options({
    required this.isPro,
    required this.stickerOnly,
    required this.onStickerOnly,
  });

  final bool isPro;
  final bool stickerOnly;
  final ValueChanged<bool> onStickerOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      // A rail page has its own margins.
      padding: EdgeInsets.symmetric(
        horizontal: context.windowShape.hasRail ? 0 : AppSpacing.page,
      ),
      child: Material(
        color: theme.colorScheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SwitchListTile(
              value: stickerOnly,
              onChanged: onStickerOnly,
              title: Text(
                l10n.shareStickerOnly,
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(l10n.shareStickerOnlySubtitle, style: muted),
            ),
            const Divider(),
            if (isPro)
              ListTile(
                title: Text(
                  l10n.shareWatermarkRemoved,
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(l10n.shareWithPro, style: muted),
                trailing:
                    Icon(AppIcons.check, color: theme.colorScheme.primary),
              )
            else
              ListTile(
                title: Text(
                  l10n.shareRemoveWatermark,
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(l10n.shareIncludedInPro, style: muted),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _ProBadge(),
                    Icon(AppIcons.right, color: theme.colorScheme.outline),
                  ],
                ),
                onTap: () {
                  ref.track(AnalyticsEvent.proGate, {'feature': 'watermark'});
                  unawaited(context.push(AppRoutes.pro));
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.warning60,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.star, size: 15, color: AppColors.neutral0),
          const SizedBox(width: 4),
          Text(
            'PRO',
            style: AppText.label.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral0,
            ),
          ),
        ],
      ),
    );
  }
}
