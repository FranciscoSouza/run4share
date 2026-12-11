import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/crop_screen.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/depth/cut_out.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/depth/depth_panels.dart';
import 'package:run4share/features/editor/photo_effect.dart';
import 'package:run4share/features/editor/photo_effects_panel.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/editor/style_panels.dart';
import 'package:run4share/features/editor/theme_messages.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/pro/free_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/stickers/sticker_catalogue.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/stickers/stickers_panel.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/features/video/motion_panel.dart';
import 'package:run4share/features/video/moving_canvas.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/features/video/video_template_view.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/pills.dart';

/// Step 3: the photo with its sticker. Choose a theme, move, size and turn
/// the sticker, then share (phase 5).
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  Future<Uint8List?>? _photo;

  /// Opens on the toolbar (Theme, Stickers, Your data, Photo, Motion), so
  /// every tool is in sight; the crop step has already placed a theme.
  _Panel? _panel;

  /// The selected item: [themeItemId], an extra sticker's ID, or null.
  Object? _selected;

  StickerTool? get _tool => switch (_panel) {
        _Panel.textColour => StickerTool.textColour,
        _Panel.surface => StickerTool.surface,
        _Panel.layer => StickerTool.layer,
        _ => null,
      };
  bool _detailsRequested = false;

  /// Counts up to play the motion again after a change.
  int _replay = 0;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(creationDraftProvider);
    if (draft != null) {
      _photo = ref
          .read(photoLibraryProvider)
          .preview(draft.photoId, maxSide: cropPreviewMaxSide);
      ref.track(AnalyticsEvent.editorOpen, {
        'format': draft.format.name,
        'theme_id': draft.themeId,
      });
    }
  }

  /// Which toolbar tools hold a NEW item.
  _ToolNews _toolNews() {
    ref.watch(newItemsProvider);
    final news = ref.read(newItemsProvider.notifier);
    bool sticker(String id, {required bool data}) =>
        id.startsWith('sticker:') &&
        ExtraKind.values.any(
          (k) =>
              isDataSticker(k) == data &&
              (id == 'sticker:${k.name}' ||
                  id.startsWith('sticker:${k.name}.')),
        );
    return (
      themes: news.anyNew((id) => id.startsWith('theme:')),
      stickers: news.anyNew((id) => sticker(id, data: false)),
      data: news.anyNew((id) => sticker(id, data: true)),
      photo: news.anyNew((id) => id.startsWith('effect:')),
      motion: news.anyNew((id) => id == editorMotionNewId),
      depth: news.anyNew((id) => id == depthNewId),
    );
  }

  /// The user's own photo under the same stickers: the system picker,
  /// then the crop step in this format; the canvas reloads on return.
  Future<void> _replacePhoto() async {
    final photos = ref.read(photoLibraryProvider);
    final id = await photos.pick();
    if (id == null || !mounted) return;
    final replaced = await context.push<bool>(AppRoutes.cropReplace(id));
    final draft = ref.read(creationDraftProvider);
    if (replaced != true || draft == null || !mounted) return;
    ref.track(AnalyticsEvent.photoReplaced);
    setState(() {
      _photo = photos.preview(draft.photoId, maxSide: cropPreviewMaxSide);
    });
  }

  /// A tap on something Pro without Pro: count it, open the Pro screen.
  void _proGate(String feature) {
    ref.track(AnalyticsEvent.proGate, {'feature': feature});
    unawaited(context.push(AppRoutes.pro));
  }

  ActivityFormat _format() => ActivityFormat(
        l10n: context.l10n,
        locale: Localizations.localeOf(context).toString(),
        units: ref.watch(unitsProvider),
      );

  void _chooseTheme(StickerTheme theme, StickerData data) {
    if (themeLocked(theme, isPro: ref.read(isProProvider))) {
      _proGate('theme:${theme.id}');
      return;
    }
    final missing = data.missingFor(theme);
    if (missing != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(themeMissingMessage(context.l10n, missing))),
        );
      return;
    }
    ref.read(creationDraftProvider.notifier).setTheme(theme.id, theme.position);
    ref.track(AnalyticsEvent.themeChosen, {
      'theme_id': theme.id,
      'pro': theme.pro,
    });
    ref.read(newItemsProvider.notifier).used(themeNewId(theme.id));
    unawaited(
      ref.read(appDatabaseProvider).writePreference(themePreference, theme.id),
    );
  }

  void _chooseSceneFigures() {
    ref.read(creationDraftProvider.notifier).showSceneFigures();
    ref.track(AnalyticsEvent.themeChosen, {'theme_id': 'scene', 'pro': false});
  }

  /// Anyone can try motion; Share asks for Pro while it's on.
  void _chooseMotion(VideoMotion motion) {
    ref.read(creationDraftProvider.notifier).setMotion(motion);
    ref.track(AnalyticsEvent.videoMotion, {
      'what': 'motion',
      'value': motion.name,
      'from': 'editor',
    });
    ref.read(newItemsProvider.notifier).used(editorMotionNewId);
    setState(() => _replay++);
  }

  void _select(Object? id) => setState(() {
        _selected = id;
        // Selecting hides the pickers; leaving a sticker closes its panels.
        if (id != null &&
            (_panel == _Panel.themes ||
                _panel == _Panel.stickers ||
                _panel == _Panel.data ||
                _panel == _Panel.photo ||
                _panel == _Panel.motion ||
                _panel == _Panel.depth)) {
          _panel = null;
        }
        if (id == null && _tool != null) _panel = null;
      });

  /// Undo or Redo: the stickers may be others, and so may the photo.
  void _stepBack({required bool redo}) {
    final drafts = ref.read(creationDraftProvider.notifier);
    final before = ref.read(creationDraftProvider);
    redo ? drafts.redo() : drafts.undo();
    final draft = ref.read(creationDraftProvider);
    if (draft == null) return;
    ref.track(AnalyticsEvent.editorUndo, {'what': redo ? 'redo' : 'undo'});
    setState(() {
      if (draft.photoId != before?.photoId) {
        _photo = ref
            .read(photoLibraryProvider)
            .preview(draft.photoId, maxSide: cropPreviewMaxSide);
      }
      if (_selectedPlacement(draft) == null) {
        _selected = null;
        if (_tool != null) _panel = null;
      }
      _replay++;
    });
  }

  /// Adds an extra sticker (Pro, unless it's a free one) and selects it.
  Future<void> _addExtra(ExtraKind kind, String value) async {
    if (!ref.read(isProProvider) && !extraIsFree(kind, value)) {
      _proGate('sticker:${kind.name}');
      return;
    }
    if (kind == ExtraKind.route) {
      await askRoutePrivacy(context, ref);
      if (!mounted) return;
    }
    final id = ref.read(creationDraftProvider.notifier).addExtra(kind, value);
    ref.track(AnalyticsEvent.stickerAdded, {'kind': kind.name});
    ref.read(newItemsProvider.notifier).used(extraNewId(kind, value));
    setState(() {
      _panel = null;
      _selected = id;
    });
  }

  /// Share, unless the image carries Pro-only stickers (a free template's
  /// chart or route) and there's no Pro: then say so first.
  Future<void> _share(CreationDraft draft) async {
    if (draft.extras.any((e) => e.kind == ExtraKind.route)) {
      final open = !ref.read(routePrivacyProvider).asked;
      if (!await askRoutePrivacy(context, ref) || !mounted) return;
      // Just hidden: seen on the image before it's shared.
      if (open && ref.read(routePrivacyProvider).hide) return;
    }
    if (ref.read(isProProvider) || !draftNeedsPro(draft)) {
      ref.track(AnalyticsEvent.shareOpen);
      setState(() => _selected = null);
      await context.push(
        draft.isVideo ? AppRoutes.videoShare : AppRoutes.share,
      );
      return;
    }
    ref.track(AnalyticsEvent.proGate, {'feature': 'share'});
    final l10n = context.l10n;
    final seePro = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          draft.isVideo
              ? l10n.editorProVideoTitle
              : l10n.editorProStickersTitle,
        ),
        content: Text(
          draft.isVideo ? l10n.editorProVideoBody : l10n.editorProStickersBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.editorProStickersSeePro),
          ),
        ],
      ),
    );
    if (seePro ?? false) {
      if (mounted) await context.push(AppRoutes.pro);
    }
  }

  /// The colour shown as chosen in the text colour panel, for whichever
  /// sticker is selected.
  StickerColour _selectedColour(CreationDraft draft) {
    if (_selected case final int id) {
      final extra = draft.extras.where((e) => e.id == id).firstOrNull;
      if (extra != null) return extra.colour ?? defaultColour(extra.kind);
    }
    return draft.style.colour ??
        themeById(draft.themeId)?.colour ??
        StickerColour.white;
  }

  void _place(Object id, StickerPlacement placement) {
    final drafts = ref.read(creationDraftProvider.notifier);
    if (id case final int extra) {
      drafts.placeExtra(extra, placement);
    } else {
      drafts.place(placement);
    }
  }

  StickerPlacement? _selectedPlacement(CreationDraft draft) =>
      switch (_selected) {
        final int id =>
          draft.extras.where((e) => e.id == id).firstOrNull?.placement,
        themeItemId => draft.sticker,
        _ => null,
      };

  /// Anyone can try a surface; Share asks for Pro while there's one.
  void _setSurface(StickerSurface surface) {
    final draft = ref.read(creationDraftProvider);
    final placement = draft == null ? null : _selectedPlacement(draft);
    if (placement == null) return;
    _place(_selected!, placement.copyWith(surface: surface));
  }

  void _chooseLook(SurfaceLook look) {
    final draft = ref.read(creationDraftProvider);
    final placement = draft == null ? null : _selectedPlacement(draft);
    if (placement == null) return;
    _setSurface(placement.surface.copyWith(look: look));
    _surfaceUsed(look.name);
  }

  void _surfaceUsed(String value) {
    ref
      ..track(AnalyticsEvent.stickerStyle, {'what': 'surface', 'value': value})
      ..read(newItemsProvider.notifier).used(surfaceNewId);
  }

  /// Anyone can try Depth; Share asks for Pro for more than Behind you.
  void _depthUsed(String what, String value) {
    ref
      ..track(AnalyticsEvent.depth, {'what': what, 'value': value})
      ..read(newItemsProvider.notifier).used(depthNewId);
  }

  void _chooseDepth(DepthMode mode) {
    ref.read(creationDraftProvider.notifier).setDepthMode(mode);
    _depthUsed('mode', mode.name);
  }

  void _setColourPop(bool on) {
    ref.read(creationDraftProvider.notifier).setColourPop(on: on);
    _depthUsed('colour_pop', on ? 'on' : 'off');
  }

  void _chooseLayer(StickerLayer layer) {
    final draft = ref.read(creationDraftProvider);
    final placement = draft == null ? null : _selectedPlacement(draft);
    if (placement == null) return;
    _place(_selected!, placement.copyWith(layer: layer));
    _depthUsed('layer', layer.name);
  }

  void _touchUp() => unawaited(context.push(AppRoutes.touchUp));

  void _findAgain(CreationDraft draft) =>
      ref.invalidate(subjectProvider(draft.photoCrop));

  /// Makes sure the draft's theme can be drawn; else takes the first that
  /// can (e.g. a template theme the activity has no data for).
  void _ensureUsableTheme(CreationDraft draft, StickerData data) {
    // A scene has no theme on it until one is chosen.
    if (draft.sceneId != null && draft.sticker == null) return;
    final current = themeById(draft.themeId);
    if (current != null && data.supports(current)) return;
    for (final theme in stickerThemes) {
      if (data.supports(theme)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref
                .read(creationDraftProvider.notifier)
                .setTheme(theme.id, theme.position, undoable: false);
          }
        });
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(creationDraftProvider);
    final drafts = ref.read(creationDraftProvider.notifier);
    final activity = draft == null
        ? null
        : ref.watch(activityByIdProvider(draft.activityId)).value;

    if (activity != null && !_detailsRequested) {
      _detailsRequested = true;
      unawaited(ref.read(stravaSyncProvider.notifier).fetchDetails(activity));
    }

    final format = _format();
    final data = activity == null ? null : stickerDataFor(activity, format);
    final facts = draft == null
        ? null
        : ref.watch(stickerFactsProvider(draft.activityId));
    if (draft != null && data != null) _ensureUsableTheme(draft, data);
    // Looked for only once it's needed.
    final cutOut = draft != null &&
            draft.canHaveDepth &&
            (draft.usesDepth ||
                _panel == _Panel.depth ||
                _panel == _Panel.layer)
        ? watchCutOut(ref, draft)
        : const AsyncValue<ui.Image?>.data(null);

    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(AppIcons.back, size: 30),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => context.pop(),
              ),
              // The activity's name gave way to these (Francisco, 10 Dec
              // 2026).
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(AppIcons.undo),
                    tooltip: l10n.editorUndo,
                    onPressed: draft != null && drafts.canUndo
                        ? () => _stepBack(redo: false)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    icon: const Icon(AppIcons.redo),
                    tooltip: l10n.editorRedo,
                    onPressed: draft != null && drafts.canRedo
                        ? () => _stepBack(redo: true)
                        : null,
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: AppPill(
                    label: l10n.actionShare,
                    icon: AppIcons.share,
                    onPressed: draft == null ? null : () => _share(draft),
                  ),
                ),
              ],
            ),
            body: draft == null || data == null
                ? const Center(child: CircularProgressIndicator())
                : FutureBuilder<Uint8List?>(
                    future: _photo,
                    builder: (context, snapshot) {
                      final bytes = snapshot.data;
                      if (bytes == null) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final isPro = ref.watch(isProProvider);
                      final scene = videoTemplateById(draft.sceneId);
                      final stats = SceneStats.of(activity!, format);
                      return LoopClock(
                        playing: draft.isVideo,
                        replay: _replay,
                        builder: (context, moment) => Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.xl,
                                  AppSpacing.sm,
                                  AppSpacing.xl,
                                  AppSpacing.lg,
                                ),
                                child: Center(
                                  child: LookBuilder(
                                    // All there while one is being worked on.
                                    timing:
                                        _selected == null ? draft.timing : null,
                                    moment: moment,
                                    builder: (context, look) {
                                      final shown = stickersAt(
                                        draft,
                                        activity,
                                        format,
                                        facts,
                                        look,
                                      );
                                      return StoryCanvas(
                                        watermark: !isPro && scene == null,
                                        foreground:
                                            sceneMark(draft, watermark: !isPro),
                                        format: draft.format,
                                        background: DraftBackground(
                                          draft: draft,
                                          bytes: bytes,
                                          stats: stats,
                                          moment: moment,
                                        ),
                                        theme: themeById(draft.themeId),
                                        data: shown.data,
                                        themeOpacity: shown.theme,
                                        placement: draft.sticker,
                                        style: draft.style,
                                        effect: draft.effect,
                                        cutOut: cutOut.value,
                                        colourPop: draft.depth.colourPop,
                                        layers: draft.canHaveDepth,
                                        extras: shown.extras,
                                        editable: true,
                                        selected: _selected,
                                        activeTool: _tool,
                                        handleLabels: HandleLabels(
                                          rotate: l10n.editorRotate,
                                          resize: l10n.editorResize,
                                          remove: l10n.editorRemove,
                                          textColour: l10n.editorTextColour,
                                          surface: l10n.surfaceTitle,
                                          layer: l10n.layerTitle,
                                        ),
                                        onSelect: _select,
                                        onTool: (id, tool) => setState(() {
                                          final panel = switch (tool) {
                                            StickerTool.textColour =>
                                              _Panel.textColour,
                                            StickerTool.surface =>
                                              _Panel.surface,
                                            StickerTool.layer => _Panel.layer,
                                          };
                                          _panel =
                                              _panel == panel ? null : panel;
                                        }),
                                        onPlacement: _place,
                                        onRemove: (id) {
                                          setState(() {
                                            _selected = null;
                                            _panel = null;
                                          });
                                          final drafts = ref.read(
                                            creationDraftProvider.notifier,
                                          );
                                          if (id case final int extra) {
                                            drafts.removeExtra(extra);
                                          } else {
                                            drafts.removeSticker();
                                          }
                                          ref.track(
                                              AnalyticsEvent.stickerRemoved, {
                                            'which':
                                                id is int ? 'extra' : 'theme',
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            _BottomPanel(
                              child: switch (_panel) {
                                _Panel.themes => _ThemeCarousel(
                                    isPro: ref.watch(isProProvider),
                                    draft: draft,
                                    data: data,
                                    bytes: bytes,
                                    scene: scene,
                                    stats: stats,
                                    onScene: _chooseSceneFigures,
                                    onChoose: (t) => _chooseTheme(t, data),
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.stickers => StickersPanel(
                                    facts: facts!,
                                    canReadGear: ref.watch(canReadGearProvider),
                                    onReconnect: () =>
                                        context.push(AppRoutes.connectStrava),
                                    history:
                                        ref.watch(activitiesProvider).value ??
                                            const [],
                                    isPro: ref.watch(isProProvider),
                                    onAdd: _addExtra,
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.data => StickersPanel(
                                    data: true,
                                    facts: facts!,
                                    canReadGear: ref.watch(canReadGearProvider),
                                    onReconnect: () =>
                                        context.push(AppRoutes.connectStrava),
                                    history: const [],
                                    isPro: ref.watch(isProProvider),
                                    onAdd: _addExtra,
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.photo => PhotoEffectsPanel(
                                    bytes: bytes,
                                    crop: draft.crop,
                                    selected: draft.effect,
                                    isPro: ref.watch(isProProvider),
                                    onChoose: (effect) {
                                      ref
                                          .read(creationDraftProvider.notifier)
                                          .setEffect(effect);
                                      ref.track(AnalyticsEvent.photoEffect, {
                                        'effect': effect.name,
                                      });
                                      ref
                                          .read(newItemsProvider.notifier)
                                          .used(effectNewId(effect));
                                    },
                                    onClose: () =>
                                        setState(() => _panel = null),
                                    title:
                                        scene == null ? null : l10n.videoLabel,
                                    onReplace:
                                        scene == null ? _replacePhoto : null,
                                  ),
                                _Panel.motion => MotionPanel(
                                    timing: MotionTiming(
                                      draft.motion,
                                      draft.appear,
                                      draftVideoLength,
                                    ),
                                    length: draftVideoLength,
                                    head: moment,
                                    newId: editorMotionNewId,
                                    isPro: isPro,
                                    note: scene != null
                                        ? l10n.editorMotionScene
                                        : draft.motion == VideoMotion.still
                                            ? null
                                            : l10n.editorMotionPhoto(
                                                draftVideoLength.inSeconds,
                                              ),
                                    onMotion: _chooseMotion,
                                    onAppear: ref
                                        .read(creationDraftProvider.notifier)
                                        .setAppear,
                                    onAppearDone: () =>
                                        setState(() => _replay++),
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.depth => DepthPanel(
                                    draft: draft,
                                    cutOut: cutOut,
                                    isPro: isPro,
                                    preview: (draft) => StoryCanvas(
                                      format: draft.format,
                                      background: CroppedPhoto(
                                        bytes: bytes,
                                        crop: draft.crop,
                                        aspectRatio: draft.format.ratio,
                                      ),
                                      theme: themeById(draft.themeId),
                                      data: data,
                                      placement: draft.sticker,
                                      style: draft.style,
                                      effect: draft.effect,
                                      cutOut: cutOut.value,
                                      colourPop: draft.depth.colourPop,
                                      extras: extraItems(draft, facts!),
                                      watermark: false,
                                    ),
                                    onMode: _chooseDepth,
                                    onColourPop: _setColourPop,
                                    onTouchUp: _touchUp,
                                    onOtherPhoto: _replacePhoto,
                                    onRetry: () => _findAgain(draft),
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.layer => LayerPanel(
                                    layer: _selectedPlacement(draft)?.layer ??
                                        StickerLayer.front,
                                    isRoute: draft.extras.any(
                                      (e) =>
                                          e.id == _selected &&
                                          e.kind == ExtraKind.route,
                                    ),
                                    cutOut: cutOut,
                                    isPro: isPro,
                                    onLayer: _chooseLayer,
                                    onPaint: _touchUp,
                                    onOtherPhoto: _replacePhoto,
                                    onRetry: () => _findAgain(draft),
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.textColour => TextColourPanel(
                                    selected: _selectedColour(draft),
                                    onChoose: (colour) {
                                      final drafts = ref.read(
                                        creationDraftProvider.notifier,
                                      );
                                      if (_selected case final int extra) {
                                        drafts.setExtraColour(extra, colour);
                                      } else {
                                        drafts.setColour(colour);
                                      }
                                      ref.track(AnalyticsEvent.stickerStyle, {
                                        'what': 'colour',
                                        'value': colour.name,
                                      });
                                    },
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                _Panel.surface => SurfacePanel(
                                    surface:
                                        _selectedPlacement(draft)?.surface ??
                                            StickerSurface.flat,
                                    isPro: isPro,
                                    onLook: _chooseLook,
                                    onAngles: _setSurface,
                                    onAnglesDone: () => _surfaceUsed('angles'),
                                    background: _selected == themeItemId
                                        ? draft.style.background
                                        : null,
                                    onBackground: ref
                                        .read(creationDraftProvider.notifier)
                                        .setBackground,
                                    onClose: () =>
                                        setState(() => _panel = null),
                                  ),
                                null => _Toolbar(
                                    news: _toolNews(),
                                    onThemes: () => setState(() {
                                      _panel = _Panel.themes;
                                      _selected = null;
                                    }),
                                    onStickers: () => setState(() {
                                      _panel = _Panel.stickers;
                                      _selected = null;
                                    }),
                                    onData: () => setState(() {
                                      _panel = _Panel.data;
                                      _selected = null;
                                    }),
                                    photoLabel: scene == null
                                        ? l10n.editorPhoto
                                        : l10n.videoLabel,
                                    onPhoto: () => setState(() {
                                      _panel = _Panel.photo;
                                      _selected = null;
                                    }),
                                    onMotion: () => setState(() {
                                      _panel = _Panel.motion;
                                      _selected = null;
                                      _replay++;
                                    }),
                                    onDepth: draft.canHaveDepth
                                        ? () => setState(() {
                                              _panel = _Panel.depth;
                                              _selected = null;
                                            })
                                        : null,
                                  ),
                              },
                            ),
                            if (draft.sticker == null &&
                                (scene == null || !draft.sceneFigures))
                              Container(
                                color: theme.colorScheme.surfaceContainer,
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: Text(
                                  l10n.editorAddSticker,
                                  style: theme.textTheme.bodySmall,
                                ),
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

/// What the bottom of the editor shows; null is the toolbar.
enum _Panel {
  themes,
  stickers,
  data,
  photo,
  motion,
  depth,
  textColour,
  surface,
  layer,
}

typedef _ToolNews = ({
  bool themes,
  bool stickers,
  bool data,
  bool photo,
  bool motion,
  bool depth,
});

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}

/// The editor's tools; Depth only on the user's own photos. Stickers,
/// Your data, Photo and Depth each hold free items too (phase 23), so they
/// carry no PRO mark; their tiles do. A tool holding a NEW item shows NEW.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.news,
    required this.onThemes,
    required this.onStickers,
    required this.onData,
    required this.photoLabel,
    required this.onPhoto,
    required this.onMotion,
    required this.onDepth,
  });

  final _ToolNews news;
  final VoidCallback onThemes;
  final VoidCallback onStickers;
  final VoidCallback onData;

  /// "Video" on a video template.
  final String photoLabel;
  final VoidCallback onPhoto;
  final VoidCallback onMotion;

  /// Null: not on this picture.
  final VoidCallback? onDepth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xl,
      ),
      // They share the width, so none overflows on a small phone.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Tool(
              icon: AppIcons.layers,
              label: l10n.editorTheme,
              isNew: news.themes,
              onTap: onThemes,
            ),
          ),
          Expanded(
            child: _Tool(
              icon: AppIcons.sticker,
              label: l10n.editorStickers,
              isNew: news.stickers,
              onTap: onStickers,
            ),
          ),
          Expanded(
            child: _Tool(
              icon: AppIcons.chart,
              label: l10n.stickersYourData,
              isNew: news.data,
              onTap: onData,
            ),
          ),
          Expanded(
            child: _Tool(
              icon: AppIcons.image,
              label: photoLabel,
              isNew: news.photo,
              onTap: onPhoto,
            ),
          ),
          if (onDepth case final onDepth?)
            Expanded(
              child: _Tool(
                icon: AppIcons.depth,
                label: l10n.depthTitle,
                isNew: news.depth,
                onTap: onDepth,
              ),
            ),
          Expanded(
            child: _Tool(
              icon: AppIcons.motion,
              label: l10n.videoMotion,
              isNew: news.motion,
              onTap: onMotion,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isNew = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Shows a small NEW mark.
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.thumb),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 2,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Narrower when six share a small phone.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 52),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(AppRadius.thumb),
                      ),
                      child: Icon(icon),
                    ),
                  ),
                ),
                if (isNew)
                  const Positioned(
                    right: -4,
                    top: -6,
                    child: NewBadge(small: true),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeCarousel extends StatelessWidget {
  const _ThemeCarousel({
    required this.isPro,
    required this.draft,
    required this.data,
    required this.bytes,
    required this.scene,
    required this.stats,
    required this.onScene,
    required this.onChoose,
    required this.onClose,
  });

  /// Without Pro, Pro themes carry a PRO badge.
  final bool isPro;
  final CreationDraft draft;
  final StickerData data;
  final Uint8List bytes;

  /// A video template's scene, with [stats] in it: its own figures are the
  /// first choice. Null on a photo.
  final VideoTemplate? scene;
  final SceneStats stats;
  final VoidCallback onScene;
  final ValueChanged<StickerTheme> onChoose;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // Thumbnails are square: the middle square of the chosen crop.
    final square = centreCrop(
      Size(draft.format.ratio, 1),
      ShareFormat.square,
    );
    final thumbCrop = Rect.fromLTWH(
      draft.crop.left + square.left * draft.crop.width,
      draft.crop.top + square.top * draft.crop.height,
      square.width * draft.crop.width,
      square.height * draft.crop.height,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xl,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Text(l10n.editorTheme, style: theme.textTheme.headlineSmall),
              const Spacer(),
              Flexible(
                flex: 3,
                child: Text(
                  l10n.editorThemeCount(stickerThemes.length),
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 14),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: _ThemeTile.side + 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            itemCount: stickerThemes.length + (scene == null ? 0 : 1),
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, index) {
              if (scene case final scene? when index == 0) {
                return _ThemeTile(
                  name: l10n.editorSceneFigures,
                  selected: draft.sceneFigures,
                  onTap: onScene,
                  child: withPhotoEffect(
                    draft.effect,
                    CropBox(
                      crop: thumbCrop,
                      child: CustomPaint(
                        painter: SceneViewPainter(
                          template: scene,
                          stats: stats,
                          watermark: false,
                          moment: const AlwaysStoppedAnimation(stillMoment),
                        ),
                      ),
                    ),
                  ),
                );
              }
              final t = stickerThemes[index - (scene == null ? 0 : 1)];
              final usable = data.supports(t);
              return _ThemeTile(
                name: t.name,
                selected: t.id == draft.themeId && draft.sticker != null,
                usable: usable,
                onTap: () => onChoose(t),
                badge: ItemBadge(
                  itemId: themeNewId(t.id),
                  pro: themeLocked(t, isPro: isPro),
                ),
                child: StoryCanvas(
                  format: ShareFormat.square,
                  background: CroppedPhoto(
                    bytes: bytes,
                    crop: thumbCrop,
                    aspectRatio: 1,
                  ),
                  theme: usable ? t : null,
                  data: data,
                  placement: StickerPlacement(center: t.position, scale: 1.25),
                  style: draft.style,
                  effect: draft.effect,
                  watermark: false,
                ),
              );
            },
          ),
        ),
        IconButton(
          icon: const Icon(AppIcons.down),
          tooltip: context.l10n.editorHideThemes,
          onPressed: onClose,
        ),
      ],
    );
  }
}

/// A square picture with its name under it; blue round the chosen one.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.name,
    required this.selected,
    required this.onTap,
    required this.child,
    this.usable = true,
    this.badge,
  });

  static const side = 100.0;

  final String name;
  final bool selected;

  /// False: greyed; the activity lacks something it shows.
  final bool usable;
  final VoidCallback onTap;
  final Widget? badge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: usable,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: side + 8,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.thumb + 3),
                  border: Border.all(
                    color: selected ? AppColors.primary60 : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: Stack(
                  children: [
                    Opacity(
                      opacity: usable ? 1 : 0.35,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppRadius.thumb - 2,
                        ),
                        child: SizedBox.square(
                          dimension: side - 4,
                          child: ExcludeSemantics(child: child),
                        ),
                      ),
                    ),
                    if (badge case final badge?)
                      Positioned(top: 4, right: 4, child: badge),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
