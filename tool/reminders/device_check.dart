import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/health/health_hub.dart';
import 'package:run4share/features/onboarding/onboarding.dart';
import 'package:run4share/features/reminders/reminders.dart';

/// A real reminder in a simulator or emulator: turns reminders on through
/// the app's own code (once), then saves a run in Apple Health or Health
/// Connect 20 s later (put the app in the background meanwhile).
///
/// Needs writing to the health source, which run4share never does: for the
/// check only, add `READ/WRITE_EXERCISE`, `WRITE_DISTANCE` (debug manifest)
/// or allow writing in the entitlement, and take it out again.
///
/// flutter run -t tool/reminders/device_check.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  await db.writePreference(onboardingPreference, 'true');
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      onboardingDoneAtLaunchProvider.overrideWithValue(true),
      healthConnectAtLaunchProvider.overrideWithValue(
        await HealthConnectSync.wasConnected(db),
      ),
      remindersAtLaunchProvider.overrideWithValue(
        await db.readPreference(remindersPreference) == 'true',
      ),
    ],
  );
  runApp(UncontrolledProviderScope(container: container, child: const App()));
  final health = Health();
  await health.configure();
  if (container.read(remindersProvider)) {
    debugPrint('CHECK already on');
  } else {
    await Future<void>.delayed(const Duration(seconds: 3));
    await _turnOn(container, health);
  }
  await Future<void>.delayed(const Duration(seconds: 20));
  final end = DateTime.now();
  final saved = await health.writeWorkoutData(
    activityType: HealthWorkoutActivityType.RUNNING,
    start: end.subtract(const Duration(minutes: 50)),
    end: end,
    totalDistance: 10020,
  );
  debugPrint('CHECK run saved: $saved (${Platform.operatingSystem})');
}

Future<void> _turnOn(ProviderContainer container, Health health) async {
  final write = await health.requestAuthorization(
    [HealthDataType.WORKOUT, HealthDataType.DISTANCE_DELTA],
    permissions: [HealthDataAccess.READ_WRITE, HealthDataAccess.READ_WRITE],
  );
  debugPrint('CHECK may write: $write');
  await container.read(healthConnectProvider.notifier).connect();
  debugPrint('CHECK can: ${await container.read(canRemindProvider.future)}');
  final answer =
      await container.read(remindersProvider.notifier).turnOn(from: 'ask');
  debugPrint('CHECK $answer; background: '
      '${await container.read(healthHubProvider).hasBackground()}');
}
