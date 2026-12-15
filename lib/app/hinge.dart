import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A folding phone's hinge.
enum Hinge {
  /// No hinge: an ordinary phone.
  none,
  closed,

  /// Half-folded, standing up like a laptop.
  half,
  open;

  static Hinge parse(Object? name) =>
      values.asNameMap()[name is String ? name : ''] ?? none;
}

/// iOS only (`HingeChannel.swift`, iOS 27.1 and later); elsewhere [Hinge.none].
final hingeProvider = StreamProvider<Hinge>((ref) {
  if (defaultTargetPlatform != TargetPlatform.iOS) {
    return Stream.value(Hinge.none);
  }
  return const EventChannel('run4share/hinge')
      .receiveBroadcastStream()
      .map(Hinge.parse);
});

/// Ordinary phones stay portrait (Francisco, 18 Nov 2026); a phone that
/// folds turns every way, since its open screen is made to be used both
/// ways.
final orientationsProvider = Provider<void>((ref) {
  ref.listen(hingeProvider, (previous, next) {
    final folds = (next.value ?? Hinge.none) != Hinge.none;
    if (folds == ((previous?.value ?? Hinge.none) != Hinge.none)) return;
    unawaited(
      SystemChrome.setPreferredOrientations(
        folds ? DeviceOrientation.values : [DeviceOrientation.portraitUp],
      ),
    );
  });
});
