import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/text/own_text.dart';
import 'package:run4share/features/video/video_motion.dart';

/// Output formats, chosen before editing.
enum ShareFormat {
  story(9, 16),
  feed(4, 5),
  square(1, 1);

  const ShareFormat(this.width, this.height);

  final int width;
  final int height;

  /// Width over height.
  double get ratio => width / height;
}

const formatPreference = 'creation.format';

/// The last sticker theme used, offered first next time.
const themePreference = 'creation.theme';

/// The image being made: which activity, which photo, which part of it.
///
/// The crop is kept as a fraction of the photo (0–1 on both axes), not as
/// cropped pixels, so later steps can use the full-resolution original.
@immutable
class CreationDraft {
  const CreationDraft({
    required this.activityId,
    required this.photoId,
    required this.format,
    required this.crop,
    required this.themeId,
    this.sticker,
    this.style = const StickerStyle(),
    this.extras = const [],
    this.effect = PhotoEffect.none,
    this.sceneFigures = true,
    this.motion = VideoMotion.still,
    this.appear = Duration.zero,
    this.depth = const DepthSettings(),
  });

  final int activityId;
  final String photoId;
  final ShareFormat format;

  /// Part of the photo to use, as fractions of its width and height.
  final Rect crop;

  /// The sticker theme.
  final String themeId;

  /// Where the sticker sits; null when the user removed it.
  final StickerPlacement? sticker;

  /// Text colour and background; kept when the theme changes.
  final StickerStyle style;

  /// Extra stickers (Pro): labels, time, phrases, stamps; drawn above the
  /// theme sticker in this order.
  final List<ExtraSticker> extras;

  /// A look applied to the photo only (Pro to export).
  final PhotoEffect effect;

  /// On a video template: the scene shows its own figures. Off once a
  /// theme is chosen instead.
  final bool sceneFigures;

  /// How the stickers come, and when. Anything but still makes the image
  /// a video (Pro to export).
  final VideoMotion motion;
  final Duration appear;

  /// Stickers behind the person in the photo, and Colour pop.
  final DepthSettings depth;

  /// Depth is for the user's own pictures: from the gallery or Strava, not
  /// a template's picture, a plain background or a scene.
  bool get canHaveDepth =>
      photoId.startsWith('photo:') || photoId.startsWith('strava:');

  Iterable<StickerLayer> get _layers => [
        if (sticker case final sticker?) sticker.layer,
        for (final extra in extras) extra.placement.layer,
      ];

  /// Needs the cut-out to be drawn right.
  bool get usesDepth =>
      canHaveDepth &&
      (depth.colourPop || _layers.any((l) => l != StickerLayer.front));

  /// Every sticker where [mode] puts it.
  CreationDraft inMode(DepthMode mode) {
    final hasRoute = extras.any((e) => e.kind == ExtraKind.route);
    StickerLayer layer(ExtraKind? kind) => switch (mode) {
          DepthMode.flat => StickerLayer.front,
          DepthMode.behind => StickerLayer.behind,
          // Without a route, the theme sticker does the weaving.
          DepthMode.weave => kind == (hasRoute ? ExtraKind.route : null)
              ? StickerLayer.through
              : StickerLayer.behind,
        };
    return copyWith(
      depth: depth.copyWith(mode: mode),
      sticker: sticker?.copyWith(layer: layer(null)),
      extras: [
        for (final e in extras)
          e.copyWith(placement: e.placement.copyWith(layer: layer(e.kind))),
      ],
    );
  }

  /// The mode the stickers are in; null when some were set one by one.
  DepthMode? get depthMode =>
      listEquals([..._layers], [...inMode(depth.mode)._layers])
          ? depth.mode
          : null;

  /// More than Behind you: some stickers behind and some not, one passing
  /// through, or Colour pop (Pro to export).
  bool get depthNeedsPro =>
      canHaveDepth &&
      (depth.colourPop ||
          _layers.contains(StickerLayer.through) ||
          _layers.toSet().length > 1);

  /// The video template behind the stickers; null: a photo.
  String? get sceneId => photoId.startsWith(scenePrefix)
      ? photoId.substring(scenePrefix.length)
      : null;

  bool get hasStickers => sticker != null || extras.isNotEmpty;

  /// The stickers move. Without any there's nothing to.
  bool get moves => motion != VideoMotion.still && hasStickers;

  /// Shared as an MP4, not as an image.
  bool get isVideo => sceneId != null || moves;

  MotionTiming get timing => MotionTiming(
        hasStickers ? motion : VideoMotion.still,
        appear,
        draftVideoLength,
      );

  /// Settings as JSON, stored with each creation so it can be edited again.
  Map<String, Object?> toJson() => {
        'activityId': activityId,
        'photoId': photoId,
        'format': format.name,
        'crop': [crop.left, crop.top, crop.width, crop.height],
        'themeId': themeId,
        'sticker': sticker?.toJson(),
        'style': {'colour': style.colour?.name, 'background': style.background},
        'extras': [for (final extra in extras) extra.toJson()],
        'effect': effect.name,
        'sceneFigures': sceneFigures,
        'motion': motion.name,
        'appear': appear.inSeconds,
        'depth': depth.toJson(),
      };

  /// Null if [json] isn't a draft this version understands.
  static CreationDraft? fromJson(Map<String, Object?> json) {
    try {
      final crop = (json['crop']! as List).cast<num>();
      final sticker = json['sticker'] as Map<String, Object?>?;
      final style = json['style'] as Map<String, Object?>? ?? const {};
      return CreationDraft(
        activityId: json['activityId']! as int,
        photoId: json['photoId']! as String,
        format: ShareFormat.values.byName(json['format']! as String),
        crop: Rect.fromLTWH(
          crop[0].toDouble(),
          crop[1].toDouble(),
          crop[2].toDouble(),
          crop[3].toDouble(),
        ),
        themeId: json['themeId']! as String,
        sticker: sticker == null ? null : StickerPlacement.fromJson(sticker),
        style: StickerStyle(
          colour: StickerColour.values.asNameMap()[style['colour']],
          background: (style['background'] as num?)?.toDouble() ?? 0,
        ),
        extras: [
          for (final item in (json['extras'] as List?) ?? const [])
            if (ExtraSticker.fromJson(item as Map<String, Object?>)
                case final extra?)
              extra,
        ],
        // Creations saved before effects existed have none.
        effect:
            PhotoEffect.values.asNameMap()[json['effect']] ?? PhotoEffect.none,
        sceneFigures: json['sceneFigures'] as bool? ?? true,
        motion:
            VideoMotion.values.asNameMap()[json['motion']] ?? VideoMotion.still,
        appear: Duration(seconds: json['appear'] as int? ?? 0),
        depth: DepthSettings.fromJson(json['depth'] as Map<String, Object?>?),
      );
    } on Object {
      return null;
    }
  }

  CreationDraft copyWith({
    String? photoId,
    Rect? crop,
    String? themeId,
    StickerPlacement? sticker,
    bool removeSticker = false,
    StickerStyle? style,
    List<ExtraSticker>? extras,
    PhotoEffect? effect,
    bool? sceneFigures,
    VideoMotion? motion,
    Duration? appear,
    DepthSettings? depth,
  }) =>
      CreationDraft(
        activityId: activityId,
        photoId: photoId ?? this.photoId,
        format: format,
        crop: crop ?? this.crop,
        themeId: themeId ?? this.themeId,
        sticker: removeSticker ? null : sticker ?? this.sticker,
        style: style ?? this.style,
        extras: extras ?? this.extras,
        effect: effect ?? this.effect,
        sceneFigures: sceneFigures ?? this.sceneFigures,
        motion: motion ?? this.motion,
        appear: appear ?? this.appear,
        depth: depth ?? this.depth,
      );
}

/// Photo ID of a video template's scene: `video:<template ID>`.
const scenePrefix = 'video:';

/// How long a video made in the editor lasts, as the scenes do.
const draftVideoLength = Duration(seconds: 6);

/// Looks for the background photo (phase 17; Film and Duotone, phase 26).
enum PhotoEffect { none, blackWhite, highContrast, film, duotone }

/// `ExtraSticker.value` of the splits sticker drawn as horizontal bars
/// (phase 24); '' is the original columns.
const splitBars = 'bars';

enum ExtraKind {
  /// Record, Long run, Race day, Sub-X.
  label,

  /// The start time, "05:42".
  time,

  /// A mood phrase.
  phrase,

  /// A stamp or seal.
  stamp,

  /// The shoe and its lifetime distance (8b).
  shoe,

  /// The route; value is the line style: neon, glow or dotted (8b).
  route,

  /// The elevation profile (8b).
  elevation,

  /// Per-km (or mile) splits (8b).
  splits,

  /// Heart rate over time, from the activity's streams.
  heartRate,

  /// Pace over time, from the activity's streams.
  pace,

  /// The calories as food, "≈ 1½ burgers"; value is the food (phase 25).
  food,

  /// A person's own words (phase 41); value is the text, [ExtraSticker.look]
  /// how it looks.
  text,

  /// The calories, "365 kcal" (phase 41).
  calories,

  /// The day of the week, "Sunday" (phase 41).
  weekday,
}

/// One extra sticker on the image.
@immutable
class ExtraSticker {
  const ExtraSticker({
    required this.id,
    required this.kind,
    required this.value,
    required this.placement,
    this.colour,
    this.frame = RouteFrame.none,
    this.backing = 0,
    this.look,
  });

  /// Unique within its draft.
  final int id;
  final ExtraKind kind;

  /// Which one: a label ("record", "subMark:25"), a phrase ("proud.0"), a
  /// stamp ("earlyBird"); empty for the time.
  final String value;
  final StickerPlacement placement;

  /// Null: the sticker's own colours.
  final StickerColour? colour;

  /// A route's frame (phase 39); [RouteFrame.none] for every other kind.
  final RouteFrame frame;

  /// Inside the frame: -1 solid white, 0 none, 1 solid black, as
  /// [StickerStyle.background].
  final double backing;

  /// Anything but no frame is Pro to export.
  bool get framed => kind == ExtraKind.route && frame != RouteFrame.none;
  /// How a [ExtraKind.text] looks; null for every other kind.
  final TextLook? look;

  ExtraSticker copyWith({
    StickerPlacement? placement,
    StickerColour? colour,
    RouteFrame? frame,
    double? backing,
    String? value,
    TextLook? look,
  }) =>
      ExtraSticker(
        id: id,
        kind: kind,
        value: value ?? this.value,
        placement: placement ?? this.placement,
        colour: colour ?? this.colour,
        frame: frame ?? this.frame,
        backing: backing ?? this.backing,
        look: look ?? this.look,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'value': value,
        ...placement.toJson(),
        'colour': colour?.name,
        if (frame != RouteFrame.none) 'frame': frame.name,
        if (backing != 0) 'backing': backing,
        if (look != null) 'textLook': look!.toJson(),
      };

  static ExtraSticker? fromJson(Map<String, Object?> json) {
    try {
      return ExtraSticker(
        id: json['id']! as int,
        kind: ExtraKind.values.byName(json['kind']! as String),
        value: json['value']! as String,
        placement: StickerPlacement.fromJson(json),
        colour: StickerColour.values.asNameMap()[json['colour']],
        frame:
            RouteFrame.values.asNameMap()[json['frame']] ?? RouteFrame.none,
        backing:
            (json['backing'] as num?)?.toDouble().clamp(-1.0, 1.0) ?? 0.0,
        look: json.containsKey('textLook')
            ? TextLook.fromJson(json['textLook'])
            : null,
      );
    } on Object {
      return null;
    }
  }
}

/// The shape round a route sticker (phase 39, Francisco 16 Dec 2026, from
/// https://claude.ai/artifact/LoS4DeaMoooSjjSKRstimm). Square, rounded
/// and circle are Pro to export.
enum RouteFrame {
  none,
  square,
  rounded,
  circle;

  /// The backing a frame starts with: frosted white, as in the prototype.
  static const firstBacking = -0.35;
}

/// The six text colours of the design's swatch row.
enum StickerColour {
  white(Color(0xFFFFFFFF)),
  black(Color(0xFF0D0C0A)),
  amber(Color(0xFFFFB74D)),
  red(Color(0xFFFF3B30)),
  blue(Color(0xFF2E92CE)),
  green(Color(0xFF2EAD5B));

  const StickerColour(this.color);

  final Color color;

  /// Light colours get dark text when used as a fill (Poster boxes).
  bool get isLight => color.computeLuminance() > 0.4;
}

/// How the sticker is coloured.
@immutable
class StickerStyle {
  const StickerStyle({this.colour, this.background = 0});

  /// Null: the theme's own colour (white, or amber for Poster).
  final StickerColour? colour;

  /// -1 solid white, 0 none, 1 solid black; in between, that much opacity.
  final double background;

  /// Background values this close to 0 snap to none.
  static const snap = 0.06;

  StickerStyle copyWith({StickerColour? colour, double? background}) =>
      StickerStyle(
        colour: colour ?? this.colour,
        background: background ?? this.background,
      );

  @override
  bool operator ==(Object other) =>
      other is StickerStyle &&
      other.colour == colour &&
      other.background == background;

  @override
  int get hashCode => Object.hash(colour, background);
}

/// How a sticker meets what's behind it (phase 31).
enum SurfaceLook {
  /// On top, in its own colours.
  sticker,

  /// Dark paint: texture and shadows show through. For light surfaces.
  painted,

  /// Light paint, for dark surfaces.
  light,
}

/// The wall or road a sticker lies on: its look, and the angles that lay
/// it along that surface. Anything but [flat] is Pro to export.
@immutable
class StickerSurface {
  const StickerSurface({
    this.look = SurfaceLook.sticker,
    this.tilt = 0,
    this.turn = 0,
  });

  static const flat = StickerSurface();

  final SurfaceLook look;

  /// Degrees the lines of text climb or fall, up to [maxTilt] either way.
  final int tilt;

  /// Degrees the uprights lean, up to [maxTurn] either way.
  final int turn;

  static const maxTilt = 20;
  static const maxTurn = 30;

  StickerSurface copyWith({SurfaceLook? look, int? tilt, int? turn}) =>
      StickerSurface(
        look: look ?? this.look,
        tilt: tilt ?? this.tilt,
        turn: turn ?? this.turn,
      );

  @override
  bool operator ==(Object other) =>
      other is StickerSurface &&
      other.look == look &&
      other.tilt == tilt &&
      other.turn == turn;

  @override
  int get hashCode => Object.hash(look, tilt, turn);
}

/// The sticker's centre (fractions of the canvas), size and turn, the
/// surface it lies on, and where it stands to the person in the photo.
@immutable
class StickerPlacement {
  const StickerPlacement({
    required this.center,
    this.scale = 1,
    this.rotation = 0,
    this.surface = StickerSurface.flat,
    this.layer = StickerLayer.front,
  });

  /// Placements saved before surfaces and layers existed are flat, in
  /// front.
  factory StickerPlacement.fromJson(Map<String, Object?> json) =>
      StickerPlacement(
        center: Offset(
          (json['x']! as num).toDouble(),
          (json['y']! as num).toDouble(),
        ),
        scale: (json['scale']! as num).toDouble(),
        rotation: (json['rotation']! as num).toDouble(),
        surface: StickerSurface(
          look: SurfaceLook.values.asNameMap()[json['look']] ??
              SurfaceLook.sticker,
          tilt: json['tilt'] as int? ?? 0,
          turn: json['turn'] as int? ?? 0,
        ),
        layer: StickerLayer.values.asNameMap()[json['layer']] ??
            StickerLayer.front,
      );

  Map<String, Object?> toJson() => {
        'x': center.dx,
        'y': center.dy,
        'scale': scale,
        'rotation': rotation,
        'look': surface.look.name,
        'tilt': surface.tilt,
        'turn': surface.turn,
        'layer': layer.name,
      };

  final Offset center;

  /// 1 is the theme's designed size.
  final double scale;

  /// Radians, clockwise.
  final double rotation;
  final StickerSurface surface;
  final StickerLayer layer;

  static const minScale = 0.3;
  static const maxScale = 3.0;

  StickerPlacement copyWith({
    Offset? center,
    double? scale,
    double? rotation,
    StickerSurface? surface,
    StickerLayer? layer,
  }) =>
      StickerPlacement(
        center: center ?? this.center,
        scale: scale ?? this.scale,
        rotation: rotation ?? this.rotation,
        surface: surface ?? this.surface,
        layer: layer ?? this.layer,
      );

  @override
  bool operator ==(Object other) =>
      other is StickerPlacement &&
      other.center == center &&
      other.scale == scale &&
      other.rotation == rotation &&
      other.surface == surface &&
      other.layer == layer;

  @override
  int get hashCode => Object.hash(center, scale, rotation, surface, layer);
}

/// The largest centred crop of a [photoSize] photo in [format].
Rect centreCrop(Size photoSize, ShareFormat format) {
  final photoRatio = photoSize.width / photoSize.height;
  if (photoRatio > format.ratio) {
    final w = format.ratio / photoRatio;
    return Rect.fromLTWH((1 - w) / 2, 0, w, 1);
  }
  final h = photoRatio / format.ratio;
  return Rect.fromLTWH(0, (1 - h) / 2, 1, h);
}

/// The crop as fractions of the photo, from the crop frame and the photo's
/// on-screen rectangle (both in the same coordinates).
Rect fractionalCrop({required Rect frame, required Rect photo}) {
  final rect = Rect.fromLTWH(
    (frame.left - photo.left) / photo.width,
    (frame.top - photo.top) / photo.height,
    frame.width / photo.width,
    frame.height / photo.height,
  );
  return rect.intersect(const Rect.fromLTWH(0, 0, 1, 1));
}

/// The draft in progress; null outside the creation flow.
final creationDraftProvider =
    NotifierProvider<CreationDraftNotifier, CreationDraft?>(
  CreationDraftNotifier.new,
);

class CreationDraftNotifier extends Notifier<CreationDraft?> {
  @override
  CreationDraft? build() => null;

  /// What Undo and Redo go back to, oldest first.
  final _undo = <CreationDraft>[];
  final _redo = <CreationDraft>[];

  /// A drag or a slider changes the draft many times a second: changes of
  /// one [_group] that follow each other closely are one step.
  Object? _group;
  DateTime _changedAt = DateTime(0);
  static const _maxSteps = 50;
  static const _oneStep = Duration(milliseconds: 700);

  // The editor rebuilds with every change of the draft, so plain getters
  // are always up to date there.
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// The draft after a change of the user's, which Undo takes back.
  void _edit(CreationDraft next, {Object? group}) {
    final draft = state;
    if (draft == null) return;
    final now = DateTime.now();
    final same = group != null &&
        group == _group &&
        now.difference(_changedAt) < _oneStep;
    if (!same) {
      _undo.add(draft);
      if (_undo.length > _maxSteps) _undo.removeAt(0);
    }
    _redo.clear();
    _group = group;
    _changedAt = now;
    state = next;
  }

  void undo() => _step(_undo, _redo);

  void redo() => _step(_redo, _undo);

  void _step(List<CreationDraft> from, List<CreationDraft> to) {
    final draft = state;
    if (draft == null || from.isEmpty) return;
    to.add(draft);
    _group = null;
    state = from.removeLast();
  }

  void _forget() {
    _undo.clear();
    _redo.clear();
    _group = null;
  }

  /// A new draft, or one opened again: nothing to undo yet.
  void set(CreationDraft draft) {
    _forget();
    state = draft;
  }

  void clear() {
    _forget();
    state = null;
  }

  /// Another photo under the same stickers ("Choose from my photos" in
  /// the editor); the format stays.
  void setPhoto(String photoId, Rect crop) {
    final draft = state;
    if (draft == null) return;
    _edit(
      draft.copyWith(
        photoId: photoId,
        crop: crop,
        // They belong to the photo that's gone.
        depth: draft.depth.copyWith(strokes: const []),
      ),
    );
  }

  /// Stickers come and go: those that follow the depth mode still do.
  void _change(CreationDraft draft, CreationDraft changed) {
    final mode = draft.depthMode;
    _edit(mode == null ? changed : changed.inMode(mode));
  }

  void setDepthMode(DepthMode mode) {
    final draft = state;
    if (draft != null) _edit(draft.inMode(mode));
  }

  void setColourPop({required bool on}) {
    final draft = state;
    if (draft == null) return;
    _edit(draft.copyWith(depth: draft.depth.copyWith(colourPop: on)));
  }

  void setStrokes(List<MaskStroke> strokes) {
    final draft = state;
    if (draft == null) return;
    _edit(draft.copyWith(depth: draft.depth.copyWith(strokes: strokes)));
  }

  /// Switches theme; the sticker comes back at the theme's own position,
  /// on the same surface and layer. [undoable] is false when the app, not
  /// the user, changes it.
  void setTheme(String themeId, Offset position, {bool undoable = true}) {
    final draft = state;
    if (draft == null) return;
    final changed = draft.copyWith(
      themeId: themeId,
      sticker: StickerPlacement(
        center: position,
        surface: draft.sticker?.surface ?? StickerSurface.flat,
        layer: draft.sticker?.layer ?? StickerLayer.front,
      ),
      sceneFigures: false,
    );
    if (!undoable) {
      final mode = draft.depthMode;
      state = mode == null ? changed : changed.inMode(mode);
      return;
    }
    _change(draft, changed);
  }

  /// The video template's own figures again, instead of a theme.
  void showSceneFigures() {
    final draft = state;
    if (draft == null) return;
    _edit(draft.copyWith(sceneFigures: true, removeSticker: true));
  }

  void setMotion(VideoMotion motion) {
    final draft = state;
    if (draft != null) _edit(draft.copyWith(motion: motion));
  }

  void setAppear(Duration appear) {
    final draft = state;
    if (draft != null) {
      _edit(draft.copyWith(appear: appear), group: 'appear');
    }
  }

  void place(StickerPlacement placement) {
    final draft = state;
    if (draft == null) return;
    _edit(
      draft.copyWith(sticker: placement),
      group: _moveGroup('theme', draft.sticker, placement),
    );
  }

  /// Moving, turning, sizing and tilting go on for a while; another look or
  /// layer is one tap.
  static Object? _moveGroup(
    Object sticker,
    StickerPlacement? from,
    StickerPlacement to,
  ) =>
      from?.surface.look == to.surface.look && from?.layer == to.layer
          ? ('move', sticker)
          : null;

  void setColour(StickerColour colour) {
    final draft = state;
    if (draft != null) {
      _edit(draft.copyWith(style: draft.style.copyWith(colour: colour)));
    }
  }

  void setEffect(PhotoEffect effect) {
    final draft = state;
    if (draft != null) _edit(draft.copyWith(effect: effect));
  }

  void setBackground(double value) {
    final draft = state;
    if (draft == null) return;
    final clamped = value.clamp(-1.0, 1.0);
    final snapped = clamped.abs() < StickerStyle.snap ? 0.0 : clamped;
    _edit(
      draft.copyWith(style: draft.style.copyWith(background: snapped)),
      group: 'background',
    );
  }

  /// Adds an extra sticker in the upper middle of the image; returns its
  /// ID so the editor can select it.
  int addExtra(ExtraKind kind, String value) {
    final draft = state;
    if (draft == null) return -1;
    final id = draft.extras.fold(0, (max, e) => e.id > max ? e.id : max) + 1;
    final changed = draft.copyWith(
      extras: [
        ...draft.extras,
        ExtraSticker(
          id: id,
          kind: kind,
          value: value,
          placement: const StickerPlacement(center: Offset(0.5, 0.4)),
        ),
      ],
    );
    _change(draft, changed);
    return id;
  }

  void _updateExtra(
    int id,
    ExtraSticker Function(ExtraSticker) change, {
    Object? group,
  }) {
    final draft = state;
    if (draft == null) return;
    _edit(
      draft.copyWith(
        extras: [
          for (final e in draft.extras)
            if (e.id == id) change(e) else e,
        ],
      ),
      group: group,
    );
  }

  void placeExtra(int id, StickerPlacement placement) => _updateExtra(
        id,
        (e) => e.copyWith(placement: placement),
        group: _moveGroup(
          id,
          state?.extras.where((e) => e.id == id).firstOrNull?.placement,
          placement,
        ),
      );

  /// Adds a person's own text like [addExtra]; returns its ID.
  int addText(String text, TextLook look) {
    final draft = state;
    if (draft == null) return -1;
    final id = draft.extras.fold(0, (max, e) => e.id > max ? e.id : max) + 1;
    _change(
      draft,
      draft.copyWith(
        extras: [
          ...draft.extras,
          ExtraSticker(
            id: id,
            kind: ExtraKind.text,
            value: text,
            look: look,
            placement: const StickerPlacement(center: Offset(0.5, 0.4)),
          ),
        ],
      ),
    );
    return id;
  }

  /// New words or look for the text sticker [id], where it is.
  void editText(int id, String text, TextLook look) =>
      _updateExtra(id, (e) => e.copyWith(value: text, look: look));

  void setExtraColour(int id, StickerColour colour) =>
      _updateExtra(id, (e) => e.copyWith(colour: colour));

  /// A route's frame; the first frame also gets a light backing.
  void setExtraFrame(int id, RouteFrame frame) => _updateExtra(
        id,
        (e) => e.copyWith(
          frame: frame,
          backing: e.frame == RouteFrame.none && e.backing == 0
              ? RouteFrame.firstBacking
              : null,
        ),
      );

  /// The backing inside a route's frame, snapped to none near 0.
  void setExtraBacking(int id, double value) {
    final clamped = value.clamp(-1.0, 1.0);
    final snapped = clamped.abs() < StickerStyle.snap ? 0.0 : clamped;
    _updateExtra(
      id,
      (e) => e.copyWith(backing: snapped),
      group: 'backing:$id',
    );
  }

  void removeExtra(int id) {
    final draft = state;
    if (draft == null) return;
    final changed = draft.copyWith(
      extras: [
        for (final e in draft.extras)
          if (e.id != id) e,
      ],
    );
    _change(draft, changed);
  }

  void removeSticker() {
    final draft = state;
    if (draft != null) _edit(draft.copyWith(removeSticker: true));
  }
}

/// The Popular template being followed, if any: its format and theme are
/// used by the crop and editor steps.
final templateChoiceProvider =
    NotifierProvider<TemplateChoiceNotifier, String?>(
  TemplateChoiceNotifier.new,
);

class TemplateChoiceNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  // A method reads better at call sites: choice.choose(id).
  // ignore: use_setters_to_change_properties
  void choose(String? templateId) => state = templateId;
}

/// The template picture chosen in the preview (a name in
/// `templatePhotos`); null: the user's own photo.
final templatePictureProvider =
    NotifierProvider<TemplatePictureNotifier, String?>(
  TemplatePictureNotifier.new,
);

class TemplatePictureNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  // A method reads better at call sites, as for templates.
  // ignore: use_setters_to_change_properties
  void choose(String? picture) => state = picture;
}

/// The last format chosen, offered first next time (Story when unset).
Future<ShareFormat> lastFormat(AppDatabase db) async =>
    ShareFormat.values.asNameMap()[await db.readPreference(
      formatPreference,
    )] ??
    ShareFormat.story;
