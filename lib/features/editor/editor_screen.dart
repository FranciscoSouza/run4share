import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/hinge.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/app/window_shape.dart';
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
import 'package:run4share/features/editor/sticker_view.dart' show canvasUnits;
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
import 'package:run4share/features/text/own_text.dart';
import 'package:run4share/features/text/own_text_editor.dart';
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
import 'package:run4share/shared/widgets/side_panel.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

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

  /// The canvas, for its size on screen when typing over it.
  final GlobalKey _canvasKey = GlobalKey();

  /// Around the canvas: the typing screen gets a still of the picture.
  final GlobalKey _shotKey = GlobalKey();

  /// The text sticker being typed again: hidden under the typing screen.
  int? _typing;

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

  /// An open Duo has room for the picture, a picker and the selected
  /// sticker's controls at once.
  bool get _roomy => context.windowShape.isWide || context.windowShape.isTall;

  /// A tool of the toolbar or the rail; on a closed Duo, whose rail stays
  /// in view, a second tap closes it.
  void _openTool(_Panel panel) => setState(() {
        final open = _panel == panel && context.windowShape.hasRail && !_roomy;
        _panel = open ? null : panel;
        // Nothing moves while a sticker is selected.
        if (!_roomy || panel == _Panel.motion) _selected = null;
        if (panel == _Panel.motion) _replay++;
      });

  void _remove(Object id) {
    setState(() {
      _selected = null;
      if (!_roomy || _tool != null) _panel = null;
    });
    final drafts = ref.read(creationDraftProvider.notifier);
    if (id case final int extra) {
      drafts.removeExtra(extra);
    } else {
      drafts.removeSticker();
    }
    ref.track(AnalyticsEvent.stickerRemoved, {
      'which': id is int ? 'extra' : 'theme',
    });
  }

  void _chooseColour(StickerColour colour) {
    final drafts = ref.read(creationDraftProvider.notifier);
    if (_selected case final int extra) {
      drafts.setExtraColour(extra, colour);
    } else {
      drafts.setColour(colour);
    }
    ref.track(AnalyticsEvent.stickerStyle, {
      'what': 'colour',
      'value': colour.name,
    });
  }

  void _select(Object? id) => setState(() {
        _selected = id;
        // Selecting hides the pickers; leaving a sticker closes its panels.
        if (id != null &&
            !_roomy &&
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
      if (!_roomy) _panel = null;
      _selected = id;
    });
  }

  /// The typing screen, for a new text or the text sticker [id]. Done
  /// places a new text and selects it; emptied, an old one goes.
  Future<void> _writeText([int? id]) async {
    final drafts = ref.read(creationDraftProvider.notifier);
    final old = ref
        .read(creationDraftProvider)
        ?.extras
        .where((e) => e.id == id && e.kind == ExtraKind.text)
        .firstOrNull;
    if (id != null && old == null) return;
    final width = _canvasKey.currentContext?.size?.width ??
        MediaQuery.sizeOf(context).width;
    // Without the text being edited and without handles, then a still of
    // the picture for the typing screen to show behind the words.
    setState(() {
      _typing = id;
      _selected = null;
    });
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final result = await showOwnTextEditor(
      context,
      scale: width / canvasUnits,
      picture: _still(),
      text: old?.value ?? '',
      look: old?.look ?? const TextLook(),
    );
    if (!mounted) return;
    setState(() => _typing = null);
    if (result == null) return;
    if (old != null) {
      if (result.text.isEmpty) {
        _remove(old.id);
      } else {
        drafts.editText(old.id, result.text, result.look);
        setState(() => _selected = old.id);
      }
      return;
    }
    if (result.text.isEmpty) return;
    final added = drafts.addText(result.text, result.look);
    ref.track(AnalyticsEvent.stickerAdded, {'kind': ExtraKind.text.name});
    ref.read(newItemsProvider.notifier).used(extraNewId(ExtraKind.text, ''));
    setState(() {
      if (!_roomy) _panel = null;
      _selected = added;
    });
  }

  /// The canvas as it shows now, or null if it can't be had.
  ui.Image? _still() {
    final boundary = _shotKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || boundary.debugNeedsPaint) {
      return null;
    }
    try {
      return boundary.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    } on Object {
      return null;
    }
  }

  bool _isText(Object? id) =>
      ref
          .read(creationDraftProvider)
          ?.extras
          .any((e) => e.id == id && e.kind == ExtraKind.text) ??
      false;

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

  /// The selected sticker when it's a route, for its frame controls.
  ExtraSticker? _selectedRoute(CreationDraft draft) => switch (_selected) {
        final int id => draft.extras
            .where((e) => e.id == id && e.kind == ExtraKind.route)
            .firstOrNull,
        _ => null,
      };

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
          final shape = context.windowShape;
          // Standing half-folded: the picture above the fold, everything
          // else below it.
          final laptop =
              shape.isTall && ref.watch(hingeProvider).value == Hinge.half;
          final undo = draft != null && drafts.canUndo
              ? () => _stepBack(redo: false)
              : null;
          final redo = draft != null && drafts.canRedo
              ? () => _stepBack(redo: true)
              : null;
          final share = draft == null ? null : () => _share(draft);
          // Beside or under the picture a picker is always open.
          final open = _roomy ? _panel ?? _Panel.themes : _panel;
          final bar = AppBar(
            primary: !laptop,
            backgroundColor: laptop ? theme.colorScheme.surfaceContainer : null,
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
                  onPressed: undo,
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  icon: const Icon(AppIcons.redo),
                  tooltip: l10n.editorRedo,
                  onPressed: redo,
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: AppPill(
                  label: l10n.actionShare,
                  icon: AppIcons.share,
                  onPressed: share,
                ),
              ),
            ],
          );

          final news = _toolNews();
          final tools = <_ToolItem>[
            (_Panel.themes, AppIcons.layers, l10n.editorTheme, news.themes),
            (
              _Panel.stickers,
              AppIcons.text,
              l10n.editorStickers,
              news.stickers,
            ),
            (_Panel.data, AppIcons.chart, l10n.stickersYourData, news.data),
            (
              _Panel.photo,
              AppIcons.image,
              draft?.sceneId == null ? l10n.editorPhoto : l10n.videoLabel,
              news.photo,
            ),
            if (draft?.canHaveDepth ?? false)
              (_Panel.depth, AppIcons.depth, l10n.depthTitle, news.depth),
            (_Panel.motion, AppIcons.motion, l10n.videoMotion, news.motion),
          ];
          final body = draft == null || data == null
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
                      builder: (context, moment) {
                        final canvas = LookBuilder(
                          // All there while one is being worked on.
                          timing: _selected == null ? draft.timing : null,
                          moment: moment,
                          builder: (context, look) {
                            final shown = stickersAt(
                              draft,
                              activity,
                              format,
                              facts,
                              look,
                            );
                            final story = StoryCanvas(
                              key: _canvasKey,
                              watermark: !isPro && scene == null,
                              foreground: sceneMark(draft, watermark: !isPro),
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
                              extras: [
                                for (final item in shown.extras)
                                  if (item.id != _typing) item,
                              ],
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
                              onDoubleTap: (id) {
                                if (_isText(id)) {
                                  unawaited(_writeText(id as int));
                                }
                              },
                              onTool: (id, tool) => setState(() {
                                // A text's colour is in its typing screen.
                                if (tool == StickerTool.textColour &&
                                    _isText(id)) {
                                  unawaited(_writeText(id as int));
                                  return;
                                }
                                final panel = switch (tool) {
                                  StickerTool.textColour => _Panel.textColour,
                                  StickerTool.surface => _Panel.surface,
                                  StickerTool.layer => _Panel.layer,
                                };
                                _panel = _panel == panel ? null : panel;
                              }),
                              onPlacement: _place,
                              onRemove: _remove,
                              oneHandle: shape.isWide,
                            );
                            return RepaintBoundary(
                              key: _shotKey,
                              child: story,
                            );
                          },
                        );
                        Widget panelOf(_Panel panel) => switch (panel) {
                              _Panel.themes => _ThemeCarousel(
                                  isPro: ref.watch(isProProvider),
                                  draft: draft,
                                  data: data,
                                  bytes: bytes,
                                  scene: scene,
                                  stats: stats,
                                  onScene: _chooseSceneFigures,
                                  onChoose: (t) => _chooseTheme(t, data),
                                  onClose: () => setState(() => _panel = null),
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
                                  onWrite: _writeText,
                                  onClose: () => setState(() => _panel = null),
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
                                  onClose: () => setState(() => _panel = null),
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
                                  onClose: () => setState(() => _panel = null),
                                  title: scene == null ? null : l10n.videoLabel,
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
                                  onAppearDone: () => setState(() => _replay++),
                                  onClose: () => setState(() => _panel = null),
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
                                  onClose: () => setState(() => _panel = null),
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
                                  onClose: () => setState(() => _panel = null),
                                ),
                              _Panel.textColour => TextColourPanel(
                                  selected: _selectedColour(draft),
                                  onChoose: _chooseColour,
                                  onClose: () => setState(() => _panel = null),
                                  // A route's frame, under its colours;
                                  // the Duo shows it in the controls.
                                  route: shape.isWide
                                      ? null
                                      : _selectedRoute(draft),
                                  isPro: isPro,
                                  onFrame: (frame) => drafts.setExtraFrame(
                                    _selected! as int,
                                    frame,
                                  ),
                                  onBacking: (value) =>
                                      drafts.setExtraBacking(
                                    _selected! as int,
                                    value,
                                  ),
                                ),
                              _Panel.surface => SurfacePanel(
                                  surface: _selectedPlacement(draft)?.surface ??
                                      StickerSurface.flat,
                                  isPro: isPro,
                                  onLook: _chooseLook,
                                  onAngles: _setSurface,
                                  onAnglesDone: () => _surfaceUsed('angles'),
                                  // Under the colours when side by side.
                                  background:
                                      _selected == themeItemId && !shape.isWide
                                          ? draft.style.background
                                          : null,
                                  onBackground: ref
                                      .read(creationDraftProvider.notifier)
                                      .setBackground,
                                  onClose: () => setState(() => _panel = null),
                                ),
                            };
                        final noSticker = draft.sticker == null &&
                            (scene == null || !draft.sceneFigures);
                        final selected = _selected;
                        return _EditorLayout(
                          shape: shape,
                          laptop: laptop,
                          bar: bar,
                          canvas: canvas,
                          panel: open == null ? null : panelOf(open),
                          toolbar: _Toolbar(
                            tools: tools,
                            selected: _roomy ? open : null,
                            onTap: _openTool,
                          ),
                          hint: noSticker ? l10n.editorAddSticker : null,
                          controls: selected == null ||
                                  _selectedPlacement(draft) == null
                              ? null
                              : _SelectedSticker(
                                  look: _selectedPlacement(draft)!.surface.look,
                                  colour: _selectedColour(draft),
                                  onColour: _chooseColour,
                                  background: selected == themeItemId
                                      ? draft.style.background
                                      : null,
                                  onBackground: drafts.setBackground,
                                  route: _selectedRoute(draft),
                                  isPro: ref.watch(isProProvider),
                                  onFrame: (frame) => drafts.setExtraFrame(
                                    selected as int,
                                    frame,
                                  ),
                                  onBacking: (value) => drafts.setExtraBacking(
                                    selected as int,
                                    value,
                                  ),
                                  tool: _tool,
                                  onSurface: () => setState(
                                    () => _panel = _panel == _Panel.surface
                                        ? null
                                        : _Panel.surface,
                                  ),
                                  onLayer: !draft.canHaveDepth
                                      ? null
                                      : () => setState(
                                            () => _panel =
                                                _panel == _Panel.layer
                                                    ? null
                                                    : _Panel.layer,
                                          ),
                                  onRemove: () => _remove(selected),
                                ),
                        );
                      },
                    );
                  },
                );
          if (shape.hasRail) {
            return RailScaffold(
              top: [
                const RailBack(showLabel: false),
                RailButton(
                  icon: AppIcons.share,
                  label: l10n.actionShare,
                  primary: true,
                  onTap: share,
                ),
                RailButton(
                  icon: AppIcons.undo,
                  label: l10n.editorUndo,
                  showLabel: false,
                  onTap: undo,
                ),
                RailButton(
                  icon: AppIcons.redo,
                  label: l10n.editorRedo,
                  showLabel: false,
                  onTap: redo,
                ),
              ],
              bottom: [
                for (final (panel, icon, label, isNew) in tools)
                  RailButton(
                    icon: icon,
                    label: label,
                    isNew: isNew,
                    selected: panel == open,
                    onTap: () => _openTool(panel),
                  ),
              ],
              body: body,
            );
          }
          return Scaffold(appBar: laptop ? null : bar, body: body);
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

/// A tool: its panel, icon and name, and whether it holds a NEW item.
typedef _ToolItem = (_Panel, IconData, String, bool);

/// Where the picture, the tools and the panels go in each window
/// (`design/iphone-duo/`).
class _EditorLayout extends StatelessWidget {
  const _EditorLayout({
    required this.shape,
    required this.laptop,
    required this.bar,
    required this.canvas,
    required this.panel,
    required this.toolbar,
    required this.hint,
    required this.controls,
  });

  final WindowShape shape;
  final bool laptop;
  final Widget bar;
  final Widget canvas;
  final Widget? panel;
  final Widget toolbar;

  /// Said while there's no sticker.
  final String? hint;

  /// The selected sticker's, beside the picture on an open Duo.
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final hintText = switch (hint) {
      null => null,
      final hint => Text(
          hint,
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
    };
    final picture = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Center(child: canvas),
    );
    switch (shape) {
      case WindowShape.phone:
        return Column(
          children: [
            Expanded(child: picture),
            _BottomPanel(child: panel ?? toolbar),
            if (hintText != null)
              Container(
                color: theme.colorScheme.surfaceContainer,
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: hintText,
              ),
          ],
        );

      case WindowShape.closed:
        return Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: panel == null,
                minimum: const EdgeInsets.only(top: AppSpacing.md),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Center(child: canvas),
                ),
              ),
            ),
            if (hintText != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: hintText,
              ),
            if (panel case final panel?) ...[
              const SizedBox(height: AppSpacing.md),
              _BottomPanel(child: panel),
            ],
          ],
        );

      case WindowShape.wide:
        return TwoPanes(
          left: SafeArea(
            minimum: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Column(
              children: [
                Expanded(child: Center(child: canvas)),
                if (hintText != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  hintText,
                ],
              ],
            ),
          ),
          right: SafeArea(
            minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SidePanel(
                    child: SingleChildScrollView(child: panel),
                  ),
                ),
                if (controls case final controls?) ...[
                  const Divider(),
                  controls,
                ],
              ],
            ),
          ),
        );

      case WindowShape.tall:
        final tools = [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: size.height * 0.34),
            child: SingleChildScrollView(child: panel),
          ),
          if (hintText != null) hintText,
          toolbar,
        ];
        if (!laptop) {
          return Column(
            children: [
              Expanded(child: picture),
              _BottomPanel(
                child: Column(mainAxisSize: MainAxisSize.min, children: tools),
              ),
            ],
          );
        }
        return Column(
          children: [
            SizedBox(
              height: size.height / 2,
              child: SafeArea(
                bottom: false,
                minimum: const EdgeInsets.all(AppSpacing.lg),
                child: Center(child: canvas),
              ),
            ),
            Expanded(
              child: ColoredBox(
                color: theme.colorScheme.surfaceContainer,
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      SizedBox(height: kToolbarHeight + 8, child: bar),
                      Expanded(child: SingleChildScrollView(child: panel)),
                      if (hintText != null) hintText,
                      toolbar,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// What the handles round a sticker do on a phone, beside the picture on
/// an open Duo.
class _SelectedSticker extends StatelessWidget {
  const _SelectedSticker({
    required this.look,
    required this.colour,
    required this.onColour,
    required this.background,
    required this.onBackground,
    required this.tool,
    required this.onSurface,
    required this.onLayer,
    required this.onRemove,
    this.route,
    this.isPro = false,
    this.onFrame,
    this.onBacking,
  });

  /// Non-null for a route sticker: its frame and backing (phase 39).
  final ExtraSticker? route;
  final bool isPro;
  final ValueChanged<RouteFrame>? onFrame;
  final ValueChanged<double>? onBacking;

  final SurfaceLook look;
  final StickerColour colour;
  final ValueChanged<StickerColour> onColour;

  /// Null: the sticker has no backing.
  final double? background;
  final ValueChanged<double> onBackground;
  final StickerTool? tool;
  final VoidCallback onSurface;

  /// Null: not on this picture.
  final VoidCallback? onLayer;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    // Paint is dark or light; it has no colour and no backing to choose.
    final plain = look == SurfaceLook.sticker;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.editorSelectedSticker, style: text.titleMedium),
          ),
          if (plain) ...[
            const SizedBox(height: AppSpacing.xs),
            ColourSwatches(selected: colour, onChoose: onColour, size: 46),
            if (background case final value?) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.editorBackground, style: text.bodySmall),
                  ),
                  Text(backgroundName(l10n, value), style: text.bodySmall),
                ],
              ),
              BackgroundSlider(
                value: value,
                onChanged: onBackground,
                semanticLabel: l10n.editorBackground,
                semanticValue: backgroundName(l10n, value),
                describe: (v) => backgroundName(l10n, v),
              ),
            ],
          ],
          if (route case final route?) ...[
            const SizedBox(height: AppSpacing.sm),
            RouteFrameControls(
              frame: route.frame,
              backing: route.backing,
              isPro: isPro,
              onFrame: (f) => onFrame?.call(f),
              onBacking: (v) => onBacking?.call(v),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _Action(
                  icon: AppIcons.contrast,
                  label: l10n.surfaceTitle,
                  selected: tool == StickerTool.surface,
                  onTap: onSurface,
                ),
              ),
              if (onLayer case final onLayer?) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Action(
                    icon: AppIcons.layers,
                    label: l10n.layerTitle,
                    selected: tool == StickerTool.layer,
                    onTap: onLayer,
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _Action(
                  icon: AppIcons.trash,
                  label: l10n.editorRemove,
                  onTap: onRemove,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// An icon and its name side by side, for [_SelectedSticker].
class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colours.primary : colours.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          child: SizedBox(
            height: 46,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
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

/// The editor's tools; Depth only on the user's own photos. Stickers,
/// Your data, Photo and Depth each hold free items too (phase 23), so they
/// carry no PRO mark; their tiles do. A tool holding a NEW item shows NEW.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.tools,
    required this.selected,
    required this.onTap,
  });

  final List<_ToolItem> tools;

  /// The one open above, where both fit.
  final _Panel? selected;
  final ValueChanged<_Panel> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: selected == null ? AppSpacing.xl : AppSpacing.sm,
        ),
        // They share the width, so none overflows on a small phone.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (panel, icon, label, isNew) in tools)
              Expanded(
                child: _Tool(
                  icon: icon,
                  label: label,
                  isNew: isNew,
                  selected: panel == selected,
                  onTap: () => onTap(panel),
                ),
              ),
          ],
        ),
      );
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isNew = false,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Shows a small NEW mark.
  final bool isNew;
  final bool selected;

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
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHigh,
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
    final count = stickerThemes.length + (scene == null ? 0 : 1);
    Widget tile(BuildContext context, int index) {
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
    }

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
        if (SidePanel.of(context))
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.xs,
              mainAxisExtent: _ThemeTile.side + 36,
            ),
            itemCount: count,
            itemBuilder: tile,
          )
        else
          SizedBox(
            height: _ThemeTile.side + 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              itemCount: count,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.md),
              itemBuilder: tile,
            ),
          ),
        if (!SidePanel.of(context))
          PanelClose(label: l10n.editorHideThemes, onClose: onClose),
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
