import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';

/// Features Francisco can turn off for everyone without a release, in
/// Firebase › Remote Config (24 Dec 2026: the recap, in case Strava's
/// request limit is reached). Each is on until Firebase says otherwise.
enum RemoteFlag {
  recap('recap_enabled');

  const RemoteFlag(this.key);

  /// The parameter's name in Firebase, a Boolean.
  final String key;
}

abstract interface class RemoteFlags {
  /// As last fetched, also when offline.
  bool isOn(RemoteFlag flag);

  /// Asks Firebase again; it answers from the phone when asked too often.
  Future<void> refresh();

  /// Something was changed in Firebase while the app is open.
  Stream<void> get changes;
}

/// Everything on: tests, and builds without a Firebase project.
class NoRemoteFlags implements RemoteFlags {
  const NoRemoteFlags();

  @override
  bool isOn(RemoteFlag flag) => true;

  @override
  Future<void> refresh() async {}

  @override
  Stream<void> get changes => const Stream.empty();
}

class FirebaseRemoteFlags implements RemoteFlags {
  FirebaseRemoteFlags(this._config);

  final FirebaseRemoteConfig _config;

  @override
  bool isOn(RemoteFlag flag) => _config.getBool(flag.key);

  @override
  Future<void> refresh() async {
    try {
      await _config.fetchAndActivate();
    } on Object catch (error) {
      debugPrint('Remote flags not fetched: $error');
    }
  }

  @override
  Stream<void> get changes => _config.onConfigUpdated
      .asyncMap((_) => _config.activate())
      .handleError((Object e) => debugPrint('Remote flags: $e'));
}

/// After Firebase started. Uses what was fetched last time, so the app
/// doesn't wait for the network to open.
Future<RemoteFlags> startRemoteFlags() async {
  try {
    final config = FirebaseRemoteConfig.instance;
    await config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(minutes: 15),
      ),
    );
    await config.setDefaults({for (final f in RemoteFlag.values) f.key: true});
    await config.activate();
    return FirebaseRemoteFlags(config);
  } on Object catch (error) {
    debugPrint('Remote flags off: $error');
    return const NoRemoteFlags();
  }
}

final remoteFlagsProvider =
    Provider<RemoteFlags>((ref) => const NoRemoteFlags());

/// Whether the recap is offered. Asked again when the app is opened or
/// comes back to the screen, and told when it changes meanwhile.
final recapEnabledProvider =
    NotifierProvider<RecapEnabled, bool>(RecapEnabled.new);

class RecapEnabled extends Notifier<bool> {
  @override
  bool build() {
    final flags = ref.watch(remoteFlagsProvider);
    final changes = flags.changes.listen((_) => _read());
    final life = AppLifecycleListener(onResume: () => unawaited(_refresh()));
    ref
      ..onDispose(changes.cancel)
      ..onDispose(life.dispose);
    unawaited(_refresh());
    return flags.isOn(RemoteFlag.recap);
  }

  Future<void> _refresh() async {
    await ref.read(remoteFlagsProvider).refresh();
    if (ref.mounted) _read();
  }

  void _read() => state = ref.read(remoteFlagsProvider).isOn(RemoteFlag.recap);
}
