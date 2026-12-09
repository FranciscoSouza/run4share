import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/depth/subject_segmenter.dart';
import 'package:run4share/features/photos/photo_library.dart';

/// One crop of one photo.
typedef PhotoCrop = ({String photoId, Rect crop, ShareFormat format});

extension DraftPhotoCrop on CreationDraft {
  PhotoCrop get photoCrop => (photoId: photoId, crop: crop, format: format);
}

/// Longest side of the photo the subject is looked for in.
const _photoMaxSide = 3072;

/// Who or what stands out in the photo, before any touch-up; null when
/// nothing does. Kept while a screen of the creation flow uses it, never
/// on disk: the phone finds it again in a moment.
final FutureProviderFamily<ui.Image?, PhotoCrop> subjectProvider =
    FutureProvider.autoDispose.family<ui.Image?, PhotoCrop>(
  (ref, photo) async {
    final bytes = await ref
        .watch(photoLibraryProvider)
        .preview(photo.photoId, maxSide: _photoMaxSide);
    if (bytes == null) {
      throw const SegmenterException(SegmenterFailure.failed, 'no photo');
    }
    return await ref
        .watch(subjectSegmenterProvider)
        .find(bytes, crop: photo.crop, ratio: photo.format.ratio);
  },
  // "Try again" is the user's.
  retry: (_, __) => null,
);

typedef _Touched = ({PhotoCrop photo, List<MaskStroke> strokes});

/// [subjectProvider] with the draft's touch-ups.
final FutureProviderFamily<ui.Image?, _Touched> _touchedProvider =
    FutureProvider.autoDispose.family<ui.Image?, _Touched>(
  (ref, touched) async {
    final ui.Image? found;
    try {
      found = await ref.watch(subjectProvider(touched.photo).future);
    } on Object {
      // Painted by hand, it needs no finding.
      return await paintedMask(null, touched.strokes, touched.photo.format);
    }
    return await paintedMask(found, touched.strokes, touched.photo.format);
  },
  retry: (_, __) => null,
);

/// The cut-out [draft] is drawn with; null value when there's none.
AsyncValue<ui.Image?> watchCutOut(WidgetRef ref, CreationDraft draft) =>
    draft.depth.strokes.isEmpty
        ? ref.watch(subjectProvider(draft.photoCrop))
        : ref.watch(
            _touchedProvider(
              (photo: draft.photoCrop, strokes: draft.depth.strokes),
            ),
          );

/// [found] with [strokes] painted into it.
@visibleForTesting
Future<ui.Image> paintedMask(
  ui.Image? found,
  List<MaskStroke> strokes,
  ShareFormat format,
) async {
  final size = Size(
    maskWidth.toDouble(),
    (maskWidth / format.ratio).roundToDouble(),
  );
  final recorder = ui.PictureRecorder();
  paintMask(Canvas(recorder, Offset.zero & size), size, found, strokes);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  picture.dispose();
  return image;
}

/// Paints the cut-out, white, over all of [size]. Needs a layer of its own:
/// strokes that take away clear what's under them.
void paintMask(
  Canvas canvas,
  Size size,
  ui.Image? found,
  List<MaskStroke> strokes,
) {
  if (found != null) paintWhole(canvas, size, found, Paint());
  for (final stroke in strokes) {
    final brush = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..blendMode = stroke.add ? BlendMode.srcOver : BlendMode.dstOut
      ..strokeWidth = stroke.width * size.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      // As soft as the edge the phone finds.
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width / 720);
    Offset at(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final path = Path();
    for (final (i, p) in stroke.points.indexed) {
      final to = at(p);
      if (i == 0) {
        // A tap is a dot.
        path
          ..moveTo(to.dx, to.dy)
          ..lineTo(to.dx + 0.01, to.dy);
      } else {
        path.lineTo(to.dx, to.dy);
      }
    }
    canvas.drawPath(path, brush);
  }
}

/// [image] over all of [size].
void paintWhole(Canvas canvas, Size size, ui.Image image, Paint paint) =>
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      paint..filterQuality = FilterQuality.medium,
    );

/// Shows [child], which fills the canvas, only where the cut-out [mask]
/// lets it. [keep]: only the subject stays. Otherwise the subject covers
/// it within [region] (fractions of the canvas), so [child] stands behind
/// the person there and in front elsewhere.
///
/// The sticker itself gets the hole, rather than the person being drawn
/// again on top: stickers keep their order, and a picture of the stickers
/// alone (Motion) can be laid over the photo.
class Masked extends SingleChildRenderObjectWidget {
  const Masked({
    required this.mask,
    this.keep = false,
    this.region = whole,
    super.child,
    super.key,
  });

  static const whole = Rect.fromLTWH(0, 0, 1, 1);

  final ui.Image mask;
  final bool keep;
  final Rect region;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMasked(mask, region, keep: keep);

  @override
  void updateRenderObject(
    BuildContext context,
    // Private to this file, like the widget's only user.
    // ignore: library_private_types_in_public_api
    _RenderMasked renderObject,
  ) =>
      renderObject.set(mask, region, keep: keep);
}

class _RenderMasked extends RenderProxyBox {
  _RenderMasked(this._mask, this._region, {required bool keep}) : _keep = keep;

  ui.Image _mask;
  Rect _region;
  bool _keep;

  void set(ui.Image mask, Rect region, {required bool keep}) {
    if (mask == _mask && region == _region && keep == _keep) return;
    _mask = mask;
    _region = region;
    _keep = keep;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final part = Rect.fromLTWH(
      _region.left * size.width,
      _region.top * size.height,
      _region.width * size.width,
      _region.height * size.height,
    );
    if (part.isEmpty) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final masking = (layer as ShaderMaskLayer?) ?? ShaderMaskLayer();
    layer = masking
      // Measured from the corner of the part it covers.
      ..shader = ImageShader(
        _mask,
        TileMode.clamp,
        TileMode.clamp,
        (Matrix4.translationValues(-part.left, -part.top, 0)
              ..scaleByDouble(
                size.width / _mask.width,
                size.height / _mask.height,
                1,
                1,
              ))
            .storage,
        filterQuality: FilterQuality.medium,
      )
      ..maskRect = part.shift(offset)
      ..blendMode = _keep ? BlendMode.dstIn : BlendMode.dstOut;
    context.pushLayer(masking, super.paint, offset);
  }
}
