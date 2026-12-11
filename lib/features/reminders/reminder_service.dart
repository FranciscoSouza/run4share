import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the phone needs to write a reminder by itself, while run4share
/// isn't running: the sentences in the app's language, and how distances
/// are written.
class ReminderTexts {
  const ReminderTexts({
    required this.channel,
    required this.sentences,
    required this.metresPerUnit,
    required this.unit,
    required this.decimal,
  });

  /// Name of the notification category in Android's settings.
  final String channel;

  /// By sport, part of the day and whether there is a distance
  /// (`run.morning.distance`); [distanceMark] is where the distance goes.
  final Map<String, String> sentences;
  final double metresPerUnit;
  final String unit;

  /// The decimal sign: "10.02" or "10,02".
  final String decimal;

  static const distanceMark = '{distance}';

  String toJson() => jsonEncode({
        'channel': channel,
        'sentences': sentences,
        'metresPerUnit': metresPerUnit,
        'unit': unit,
        'decimal': decimal,
      });
}

/// The phone's side of "Your workout is ready": notices new workouts in
/// Apple Health or Health Connect and shows the notification. Behind an
/// interface so tests can fake it.
abstract interface class ReminderService {
  /// Asks for the phone's notification permission (shown once; later calls
  /// only answer). True when allowed.
  Future<bool> askPermission();

  /// Whether notifications are allowed now.
  Future<bool> allowed();

  /// Whether the phone wakes run4share for new workouts. On iPhone that
  /// needs Background App Refresh, which only the person can turn on.
  Future<bool> canWake();

  /// Starts watching, or updates the texts while watching.
  Future<void> start(ReminderTexts texts);

  Future<void> stop();

  /// Workouts already in the app, so they aren't announced.
  Future<void> seen(List<String> workoutIds);

  /// The workout of a tapped notification, once; null when there is none.
  Future<String?> takeOpened();

  /// A notification was tapped: ask [takeOpened].
  Stream<void> get opened;

  /// The phone's notification settings for run4share.
  Future<void> openSettings();
}

class DeviceReminderService implements ReminderService {
  DeviceReminderService() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'opened') _opened.add(null);
    });
  }

  static const _channel = MethodChannel('run4share/reminder');
  final _opened = StreamController<void>.broadcast();

  @override
  Stream<void> get opened => _opened.stream;

  @override
  Future<bool> askPermission() async =>
      await _channel.invokeMethod<bool>('askPermission') ?? false;

  @override
  Future<bool> allowed() async =>
      await _channel.invokeMethod<bool>('allowed') ?? false;

  @override
  Future<bool> canWake() async =>
      await _channel.invokeMethod<bool>('canWake') ?? true;

  @override
  Future<void> start(ReminderTexts texts) =>
      _channel.invokeMethod('start', {'texts': texts.toJson()});

  @override
  Future<void> stop() => _channel.invokeMethod('stop');

  @override
  Future<void> seen(List<String> workoutIds) =>
      _channel.invokeMethod('seen', {'ids': workoutIds});

  @override
  Future<String?> takeOpened() => _channel.invokeMethod<String>('takeOpened');

  @override
  Future<void> openSettings() => _channel.invokeMethod('openSettings');
}

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => DeviceReminderService(),
);
