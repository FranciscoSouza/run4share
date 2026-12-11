import 'dart:async';

import 'package:run4share/features/reminders/reminder_service.dart';

class FakeReminderService implements ReminderService {
  /// What the phone's question answers.
  bool grant = true;
  bool isAllowed = false;
  int asked = 0;
  int settingsOpened = 0;
  bool running = false;
  bool wakes = true;
  ReminderTexts? texts;
  final seenIds = <String>[];
  final _opened = StreamController<void>.broadcast();
  String? openedId;

  /// A tap on the notification of workout [id].
  void tapNotification(String id) {
    openedId = id;
    _opened.add(null);
  }

  @override
  Stream<void> get opened => _opened.stream;

  @override
  Future<bool> askPermission() async {
    asked++;
    return isAllowed = grant;
  }

  @override
  Future<bool> allowed() async => isAllowed;

  @override
  Future<bool> canWake() async => wakes;

  @override
  Future<void> start(ReminderTexts texts) async {
    running = true;
    this.texts = texts;
  }

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> seen(List<String> workoutIds) async =>
      seenIds.addAll(workoutIds);

  @override
  Future<String?> takeOpened() async {
    final id = openedId;
    openedId = null;
    return id;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}
