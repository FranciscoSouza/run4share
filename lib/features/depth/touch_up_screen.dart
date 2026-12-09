import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/crop_screen.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/depth/cut_out.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/l10n/l10n.dart';

/// A brush that adds to the cut-out or takes away from it: the subject is
/// bright, the rest of the photo dark. One finger paints, two zoom.
class TouchUpScreen extends ConsumerStatefulWidget {
  const TouchUpScreen({super.key});

  @override
  ConsumerState<TouchUpScreen> createState() => _TouchUpScreenState();
}

class _TouchUpScreenState extends ConsumerState<TouchUpScreen> {
  static const _maxZoom = 6.0;

  Future<Uint8List?>? _photo;
  late List<MaskStroke> _strokes;
  bool _adding = true;

  /// The brush on screen, whatever the zoom: zooming in paints finer.
  double _brush = 32;

  double _zoom = 1;
  Offset _shift = Offset.zero;

  final _fingers = <int, Offset>{};

  /// The stroke being painted.
  List<Offset>? _painting;

  /// Where two fingers started: the point on the picture between them, how
  /// far apart they were, and the zoom then.
  ({Offset point, double distance, double zoom})? _pinch;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(creationDraftProvider);
    _strokes = draft?.depth.strokes ?? const [];
    if (draft != null) {
      _photo = ref
          .read(photoLibraryProvider)
          .preview(draft.photoId, maxSide: cropPreviewMaxSide);
    }
  }

  Offset _onPicture(Offset at) => (at - _shift) / _zoom;

  MaskStroke _stroke(List<Offset> points, Size size) => MaskStroke(
        add: _adding,
        width: _brush / _zoom / size.width,
        points: points,
      );

  void _paintTo(Offset at, Size size) {
    final p = _onPicture(at);
    final next = Offset(p.dx / size.width, p.dy / size.height);
    final points = _painting!;
    // Finer than this only makes the saved stroke longer.
    if (points.isEmpty || (next - points.last).distance * _zoom > 0.004) {
      _painting = [...points, next];
    }
  }

  void _startPinch() {
    final [a, b, ...] = [..._fingers.values];
    _pinch = (
      point: _onPicture((a + b) / 2),
      distance: math.max((a - b).distance, 1),
      zoom: _zoom,
    );
  }

  void _movePinch(Size size) {
    final pinch = _pinch!;
    final [a, b, ...] = [..._fingers.values];
    _zoom =
        (pinch.zoom * (a - b).distance / pinch.distance).clamp(1.0, _maxZoom);
    final shift = (a + b) / 2 - pinch.point * _zoom;
    // The picture keeps filling its frame.
    _shift = Offset(
      shift.dx.clamp(size.width * (1 - _zoom), 0),
      shift.dy.clamp(size.height * (1 - _zoom), 0),
    );
  }

  void _down(PointerDownEvent event, Size size) => setState(() {
        _fingers[event.pointer] = event.localPosition;
        if (_fingers.length == 1) {
          _painting = [];
          _paintTo(event.localPosition, size);
        } else if (_fingers.length == 2) {
          // It was the first finger of a pinch.
          _painting = null;
          _startPinch();
        }
      });

  void _move(PointerMoveEvent event, Size size) {
    if (!_fingers.containsKey(event.pointer)) return;
    setState(() {
      _fingers[event.pointer] = event.localPosition;
      if (_painting != null) {
        _paintTo(event.localPosition, size);
      } else if (_pinch != null && _fingers.length >= 2) {
        _movePinch(size);
      }
    });
  }

  void _up(PointerEvent event, Size size, {bool keep = true}) => setState(() {
        _fingers.remove(event.pointer);
        if (_painting case final points? when keep) {
          _strokes = [..._strokes, _stroke(points, size)];
        }
        _painting = null;
        // A finger left over from a pinch neither paints nor zooms.
        _pinch = null;
      });

  void _done() {
    ref.read(creationDraftProvider.notifier).setStrokes(_strokes);
    ref.track(AnalyticsEvent.depth, {'what': 'touch_up'});
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(creationDraftProvider);
    final found =
        draft == null ? null : ref.watch(subjectProvider(draft.photoCrop));
    return Theme(
      data: AppTheme.dark,
      // Painting from the edge of the screen must not swipe back.
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) context.pop();
        },
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(AppIcons.close),
              tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
              onPressed: () => context.pop(),
            ),
            title: Text(l10n.depthTouchUp),
            actions: [
              TextButton(
                onPressed: draft == null ? null : _done,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary60,
                ),
                child: Text(l10n.actionDone),
              ),
            ],
          ),
          body: FutureBuilder<Uint8List?>(
            future: _photo,
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (draft == null || bytes == null || found!.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              return Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: draft.format.ratio,
                          child: LayoutBuilder(
                            builder: (context, box) => _picture(
                              box.biggest,
                              draft,
                              bytes,
                              found.value,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _tools(context),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _picture(
    Size size,
    CreationDraft draft,
    Uint8List bytes,
    ui.Image? found,
  ) {
    final painting = _painting;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _down(e, size),
      onPointerMove: (e) => _move(e, size),
      onPointerUp: (e) => _up(e, size),
      onPointerCancel: (e) => _up(e, size, keep: false),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform(
              transform: Matrix4.translationValues(_shift.dx, _shift.dy, 0)
                ..scaleByDouble(_zoom, _zoom, 1, 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CroppedPhoto(
                    bytes: bytes,
                    crop: draft.crop,
                    aspectRatio: draft.format.ratio,
                  ),
                  CustomPaint(
                    painter: _Shade(found, [
                      ..._strokes,
                      if (painting != null) _stroke(painting, size),
                    ]),
                  ),
                ],
              ),
            ),
            if (painting != null)
              Positioned.fromRect(
                rect: Rect.fromCircle(
                  center: _fingers.values.first,
                  radius: _brush / 2,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.neutral100, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tools(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _ToolButton(
                    icon: AppIcons.brush,
                    label: l10n.touchUpAdd,
                    selected: _adding,
                    onTap: () => setState(() => _adding = true),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ToolButton(
                    icon: AppIcons.eraser,
                    label: l10n.touchUpRemove,
                    selected: !_adding,
                    onTap: () => setState(() => _adding = false),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ToolButton(
                    icon: AppIcons.undo,
                    label: l10n.touchUpUndo,
                    onTap: _strokes.isEmpty
                        ? null
                        : () => setState(
                              () => _strokes =
                                  _strokes.sublist(0, _strokes.length - 1),
                            ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    l10n.touchUpBrush,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Expanded(
                  child: MergeSemantics(
                    child: Semantics(
                      label: l10n.touchUpBrush,
                      child: Slider(
                        value: _brush,
                        min: 8,
                        max: 80,
                        onChanged: (v) => setState(() => _brush = v),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Text(l10n.touchUpHint, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;

  /// Null: nothing to do.
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = selected ? AppColors.neutral0 : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Material(
          color: selected ? AppColors.neutral100 : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.thumb),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                children: [
                  Icon(icon, size: 22, color: ink),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600, color: ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Darkens everything but the cut-out.
class _Shade extends CustomPainter {
  const _Shade(this.found, this.strokes);

  final ui.Image? found;
  final List<MaskStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas
      ..saveLayer(all, Paint())
      ..drawRect(all, Paint()..color = const Color(0xB30D0C0A))
      ..saveLayer(all, Paint()..blendMode = BlendMode.dstOut);
    paintMask(canvas, size, found, strokes);
    canvas
      ..restore()
      ..restore();
  }

  // The strokes are a new list whenever they change.
  @override
  bool shouldRepaint(_Shade old) =>
      old.found != found || old.strokes != strokes;
}
