import 'dart:math' as math;
import 'dart:typed_data';

import 'package:run4share/app/material.dart';
import 'package:run4share/features/video/video_exporter.dart';

/// Which part of the window is being moved.
enum TrimPart { start, end, both }

/// The new window when [part] of [start]..[end] moves by [by], inside
/// [from]..[to]: never shorter than [shortest] or longer than
/// [maxVideoLength]. Moving both keeps the length.
(Duration, Duration) moveTrim({
  required TrimPart part,
  required Duration start,
  required Duration end,
  required Duration by,
  required Duration from,
  required Duration to,
  required Duration shortest,
}) {
  Duration within(Duration v, Duration low, Duration high) =>
      v < low ? low : (v > high ? high : v);
  Duration later(Duration a, Duration b) => a > b ? a : b;
  Duration earlier(Duration a, Duration b) => a < b ? a : b;
  switch (part) {
    case TrimPart.start:
      return (
        within(start + by, later(from, end - maxVideoLength), end - shortest),
        end,
      );
    case TrimPart.end:
      return (
        start,
        within(end + by, start + shortest, earlier(to, start + maxVideoLength)),
      );
    case TrimPart.both:
      final length = end - start;
      final moved = within(start + by, from, to - length);
      return (moved, moved + length);
  }
}

/// Small pictures of the clip with a window over the part to keep: drag
/// its ends to trim, its middle to move it.
class TrimStrip extends StatefulWidget {
  const TrimStrip({
    required this.pictures,
    required this.from,
    required this.to,
    required this.start,
    required this.end,
    required this.shortest,
    required this.startLabel,
    required this.endLabel,
    required this.describe,
    required this.onChanged,
    required this.onDone,
    super.key,
  });

  final List<Uint8List> pictures;

  /// The part of the clip the strip covers.
  final Duration from;
  final Duration to;
  final Duration start;
  final Duration end;
  final Duration shortest;
  final String startLabel;
  final String endLabel;
  final String Function(Duration) describe;
  final void Function(TrimPart part, Duration start, Duration end) onChanged;
  final VoidCallback onDone;

  @override
  State<TrimStrip> createState() => _TrimStripState();
}

class _TrimStripState extends State<TrimStrip> {
  static const _height = 60.0;
  static const _bar = 12.0;

  TrimPart _part = TrimPart.both;
  Duration _fromStart = Duration.zero;
  Duration _fromEnd = Duration.zero;
  double _dragged = 0;

  Duration get _span => widget.to - widget.from;

  double _x(Duration at, double width) =>
      (at - widget.from).inMicroseconds / _span.inMicroseconds * width;

  void _down(double x, double width) {
    final left = _x(widget.start, width);
    final right = _x(widget.end, width);
    // An end is easy to catch, yet a narrow window keeps a middle.
    final reach = math.min(28, (right - left) / 3);
    _part = x < left + reach
        ? TrimPart.start
        : x > right - reach
            ? TrimPart.end
            : TrimPart.both;
    _fromStart = widget.start;
    _fromEnd = widget.end;
    _dragged = 0;
  }

  void _move(TrimPart part, Duration start, Duration end, Duration by) {
    final (s, e) = moveTrim(
      part: part,
      start: start,
      end: end,
      by: by,
      from: widget.from,
      to: widget.to,
      shortest: widget.shortest,
    );
    widget.onChanged(part, s, e);
  }

  Widget _handle(TrimPart part, String label, Duration at) {
    const step = Duration(milliseconds: 500);
    void by(Duration d) {
      _move(part, widget.start, widget.end, d);
      widget.onDone();
    }

    return Semantics(
      slider: true,
      label: label,
      value: widget.describe(at),
      increasedValue: widget.describe(at + step),
      decreasedValue: widget.describe(at - step),
      onIncrease: () => by(step),
      onDecrease: () => by(-step),
      child: Container(
        width: _bar,
        alignment: Alignment.center,
        color: Colors.white,
        child: Container(width: 2, height: 18, color: const Color(0xFF57534E)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          final left = _x(widget.start, width);
          final right = _x(widget.end, width);
          const shade = ColoredBox(color: Color(0xB30D0C0A));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragDown: (d) => _down(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) {
              _dragged += d.delta.dx;
              _move(
                _part,
                _fromStart,
                _fromEnd,
                _span * (_dragged / width),
              );
            },
            onHorizontalDragEnd: (_) => widget.onDone(),
            onHorizontalDragCancel: widget.onDone,
            child: SizedBox(
              height: _height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ColoredBox(
                        color: const Color(0xFF3D3A36),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final picture in widget.pictures)
                              Expanded(
                                child: Image.memory(
                                  picture,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                  excludeFromSemantics: true,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: math.max(0, left),
                    child: shade,
                  ),
                  Positioned(
                    left: right,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: shade,
                  ),
                  // The bars sit outside the part that is kept, so even one
                  // second of a minute can be seen between them.
                  Positioned(
                    left: left - _bar,
                    width: right - left + _bar * 2,
                    top: -3,
                    bottom: -3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: const BoxDecoration(
                          border: Border.symmetric(
                            horizontal:
                                BorderSide(color: Colors.white, width: 3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _handle(
                              TrimPart.start,
                              widget.startLabel,
                              widget.start,
                            ),
                            _handle(TrimPart.end, widget.endLabel, widget.end),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
