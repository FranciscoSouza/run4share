import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Strava shows an activity's photo no taller than about 4:5, so a 9:16
/// story lost its top and bottom there (Francisco's iPhone, 17 Dec 2026:
/// the food sticker was cut off). The Strava copy puts the whole image on
/// a 1080 × 1350 card, over a blurred, darkened copy of itself. Images
/// already 4:5 or wider are returned as they are.
Future<Uint8List> stravaFrame(Uint8List png) async {
  const width = 1080.0;
  const height = 1350.0;
  final codec = await instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final w = image.width.toDouble();
  final h = image.height.toDouble();
  if (h / w <= height / width + 0.01) {
    image.dispose();
    return png;
  }
  final source = Rect.fromLTWH(0, 0, w, h);
  Rect centred(double scale) {
    final size = Size(w * scale, h * scale);
    return Rect.fromLTWH(
      (width - size.width) / 2,
      (height - size.height) / 2,
      size.width,
      size.height,
    );
  }

  const card = Rect.fromLTWH(0, 0, width, height);
  final recorder = PictureRecorder();
  Canvas(recorder)
    ..saveLayer(
      card,
      Paint()..imageFilter = ImageFilter.blur(sigmaX: 36, sigmaY: 36),
    )
    ..drawImageRect(
      image,
      source,
      centred(math.max(width / w, height / h)),
      Paint()..filterQuality = FilterQuality.medium,
    )
    ..restore()
    ..drawRect(card, Paint()..color = const Color(0x73000000))
    ..drawImageRect(
      image,
      source,
      centred(math.min(width / w, height / h)),
      Paint()..filterQuality = FilterQuality.high,
    );
  final picture = recorder.endRecording();
  final framed = await picture.toImage(width.toInt(), height.toInt());
  final data = await framed.toByteData(format: ImageByteFormat.png);
  picture.dispose();
  framed.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}
