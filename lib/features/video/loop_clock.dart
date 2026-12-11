import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';

/// Whether scenes and stickers move; off in tests, where they would never
/// settle.
final scenesMoveProvider = Provider<bool>((ref) => true);

/// The moment shown when nothing moves: every figure is in.
const stillMoment = Duration(milliseconds: 5200);

/// Where a video of [length] is, going round at 30 frames a second. With
/// [playing] false, or animations turned off on the phone, it stays at
/// [still]. The builder isn't called again for each frame:
/// listen to the moment.
class LoopClock extends ConsumerStatefulWidget {
  const LoopClock({
    required this.builder,
    this.playing = true,
    this.replay,
    this.length = draftVideoLength,
    this.still = stillMoment,
    super.key,
  });

  final bool playing;

  /// A new value starts again from 0.
  final Object? replay;
  final Duration length;
  final Duration still;
  final Widget Function(BuildContext context, ValueListenable<Duration> moment)
      builder;

  @override
  ConsumerState<LoopClock> createState() => _LoopClockState();
}

class _LoopClockState extends ConsumerState<LoopClock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: widget.length,
  );

  /// The frame on show, so it's drawn 30 times a second, not 120.
  late final ValueNotifier<Duration> _moment = ValueNotifier(widget.still);

  @override
  void initState() {
    super.initState();
    _clock.addListener(() {
      final frame = (_clock.value * widget.length.inSeconds * 30).floor();
      _moment.value = Duration(microseconds: frame * 1000000 ~/ 30);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update(again: false);
  }

  @override
  void didUpdateWidget(LoopClock old) {
    super.didUpdateWidget(old);
    if (old.length != widget.length) _clock.duration = widget.length;
    _update(
      again: old.replay != widget.replay || old.length != widget.length,
    );
  }

  bool _listenedTo = false;

  void _update({required bool again}) {
    final move = widget.playing &&
        ref.read(scenesMoveProvider) &&
        !MediaQuery.disableAnimationsOf(context);
    if (move == _clock.isAnimating && !(move && again)) return;
    if (!_listenedTo) return _go(move: move);
    // Telling listeners while the screen is built isn't allowed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _go(move: move);
    });
  }

  void _go({required bool move}) {
    if (move) {
      // From the start, so the figures are seen counting.
      _clock
        ..value = 0
        ..repeat();
    } else {
      _clock.stop();
      _moment.value = widget.still;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _moment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _listenedTo = true;
    return widget.builder(context, _moment);
  }
}
