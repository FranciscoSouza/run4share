import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:video_player/video_player.dart';

/// A clip to play: [start] to [end] in a loop (the whole of it without
/// [end]). With [hold] it stands still at that moment, while trimming.
@immutable
class VideoClip {
  const VideoClip(
    this.path, {
    this.start = Duration.zero,
    this.end,
    this.hold,
    this.sound = true,
    this.onPosition,
    this.again,
    this.replay = 0,
  });

  final String path;
  final Duration start;
  final Duration? end;
  final Duration? hold;
  final bool sound;

  /// Told where in the clip it is, several times a second.
  final ValueChanged<Duration>? onPosition;

  /// Given the playing picture, to draw it a second time elsewhere; null
  /// when there is none.
  final ValueNotifier<Widget?>? again;

  /// Another number: back to [start].
  final int replay;
}

/// Draws a [VideoClip], stretched to the space it's given; tests put a plain
/// box here.
final clipViewProvider = Provider<Widget Function(VideoClip clip)>(
  (ref) => (clip) => ClipPlayer(clip: clip),
);

/// Plays with Flutter's video_player. Under another screen it lets go of
/// the file: phones have few video decoders, and the export needs one.
class ClipPlayer extends StatefulWidget {
  const ClipPlayer({required this.clip, super.key});

  final VideoClip clip;

  @override
  State<ClipPlayer> createState() => _ClipPlayerState();
}

class _ClipPlayerState extends State<ClipPlayer> {
  VideoPlayerController? _player;
  bool _ready = false;
  bool _seeking = false;
  Duration? _next;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && _player == null) {
      unawaited(_open());
    } else if (!shown && _player != null) {
      _close();
    }
  }

  @override
  void didUpdateWidget(ClipPlayer old) {
    super.didUpdateWidget(old);
    final clip = widget.clip;
    if (clip.path != old.clip.path) {
      if (_player == null) return;
      _close();
      unawaited(_open());
      return;
    }
    final player = _player;
    if (player == null || !_ready) return;
    if (clip.sound != old.clip.sound) {
      unawaited(player.setVolume(clip.sound ? 1 : 0));
    }
    if (clip.replay != old.clip.replay && clip.hold == null) {
      unawaited(_seek(clip.start));
    }
    if (clip.hold case final hold?) {
      if (old.clip.hold == null) unawaited(player.pause());
      if (hold != old.clip.hold) unawaited(_seek(hold));
    } else if (old.clip.hold != null) {
      unawaited(_seek(clip.start).then((_) => _play(player)));
    }
  }

  Future<void> _open() async {
    final player = VideoPlayerController.file(
      File(widget.clip.path),
      // Don't stop the music the user is listening to.
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _player = player;
    _ready = false;
    try {
      await player.initialize();
      if (_player != player) return;
      await player.setLooping(true);
      await player.setVolume(widget.clip.sound ? 1 : 0);
      await player.seekTo(widget.clip.hold ?? widget.clip.start);
      if (_player != player || !mounted) return;
      player.addListener(_loop);
      setState(() => _ready = true);
      widget.clip.again?.value = VideoPlayer(player);
      await _play(player);
    } on Object catch (error) {
      debugPrint('Clip did not open: $error');
    }
  }

  Future<void> _play(VideoPlayerController player) async {
    if (_player == player && widget.clip.hold == null) await player.play();
  }

  /// Back to the start once the end is reached.
  void _loop() {
    final player = _player;
    final end = widget.clip.end;
    if (player != null) widget.clip.onPosition?.call(player.value.position);
    if (player == null || end == null || widget.clip.hold != null) return;
    final at = player.value.position;
    const slack = Duration(milliseconds: 400);
    if (at >= end || at < widget.clip.start - slack) {
      if (!_seeking) unawaited(_seek(widget.clip.start));
    }
  }

  /// One seek at a time; while dragging, only the latest one waits.
  Future<void> _seek(Duration to) async {
    _next = to;
    if (_seeking) return;
    _seeking = true;
    try {
      while (_next != null) {
        final target = _next!;
        _next = null;
        await _player?.seekTo(target);
      }
    } on Object catch (error) {
      debugPrint('Clip did not seek: $error');
    } finally {
      _seeking = false;
    }
  }

  void _close() {
    final player = _player;
    _player = null;
    _ready = false;
    _next = null;
    if (player == null) return;
    player.removeListener(_loop);
    // After this frame: its picture may still be on screen in this one.
    final again = widget.clip.again;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (again?.value case VideoPlayer(:final controller)
          when controller == player) {
        again!.value = null;
      }
      unawaited(player.dispose());
    });
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (_player) {
        final player? when _ready => VideoPlayer(player),
        _ => const ColoredBox(color: Color(0xFF26241F)),
      };
}
