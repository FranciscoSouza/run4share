import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/health/health_hub.dart';
import 'package:run4share/features/reminders/reminder_service.dart';
import 'package:run4share/features/settings/language.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/l10n/app_localizations.dart';

/// "Your workout is ready" (phase 36): one notification per new workout
/// in Apple Health or Health Connect, off until the person says yes.
/// Strava workouts come later: they need run4share's server.
const remindersPreference = 'reminders.on';

/// Read in `main()` before the first frame.
final remindersAtLaunchProvider = Provider<bool>((ref) => false);

final remindersProvider = NotifierProvider<Reminders, bool>(Reminders.new);

/// Whether this phone can notice workouts by itself: it has a health
/// source, recent enough. The switch and the question need it.
final canRemindProvider = FutureProvider<bool>((ref) async {
  final hub = ref.watch(healthHubProvider);
  try {
    return await hub.status() == HubStatus.available &&
        await hub.canBackground();
  } on Object {
    return false;
  }
});

enum ReminderAnswer {
  on,

  /// On, but iOS won't wake run4share: Background App Refresh is off.
  onWithoutRefresh,

  /// The phone doesn't allow run4share's notifications.
  notificationsOff,

  /// Health Connect doesn't let run4share look in the background.
  backgroundOff,
}

class Reminders extends Notifier<bool> {
  ReminderService get _service => ref.read(reminderServiceProvider);
  HealthHub get _hub => ref.read(healthHubProvider);

  @override
  bool build() => ref.read(remindersAtLaunchProvider);

  Future<ReminderAnswer> turnOn({required String from}) async {
    final answer = await _turnOn();
    ref.track(AnalyticsEvent.reminder, {
      'value': answer.name,
      'from': from,
    });
    return answer;
  }

  Future<ReminderAnswer> _turnOn() async {
    if (!await _service.askPermission()) return ReminderAnswer.notificationsOff;
    if (!await _hub.requestBackground()) return ReminderAnswer.backgroundOff;
    await _service.start(reminderTexts(ref));
    await _save(on: true);
    return await _service.canWake()
        ? ReminderAnswer.on
        : ReminderAnswer.onWithoutRefresh;
  }

  Future<void> turnOff({required String from}) async {
    ref.track(AnalyticsEvent.reminder, {'value': 'off', 'from': from});
    await _stop();
  }

  Future<void> _stop() async {
    await _service.stop();
    await _save(on: false);
  }

  Future<void> _save({required bool on}) async {
    state = on;
    await ref
        .read(appDatabaseProvider)
        .writePreference(remindersPreference, on ? 'true' : null);
  }

  /// At start-up and on coming back to the app: turned off in the phone's
  /// settings means off here too; otherwise the phone gets the sentences
  /// in today's language and units.
  Future<void> refresh() async {
    if (!state) return;
    if (!await _service.allowed() || !await _hub.hasBackground()) {
      await _stop();
      return;
    }
    await _service.start(reminderTexts(ref));
  }

  /// The health source was disconnected: nothing left to notice.
  Future<void> sourceGone() async {
    if (state) await _stop();
  }
}

/// Every sentence the phone may need, in the app's language.
ReminderTexts reminderTexts(Ref ref) {
  final locale = ref.read(languageProvider) ??
      basicLocaleListResolution(
        PlatformDispatcher.instance.locales,
        AppLocalizations.supportedLocales,
      );
  return reminderTextsFor(
    lookupAppLocalizations(locale),
    locale.toString(),
    ref.read(unitsProvider),
  );
}

const reminderSports = ['run', 'ride', 'hike', 'walk', 'workout'];

@visibleForTesting
ReminderTexts reminderTextsFor(
  AppLocalizations l10n,
  String locale,
  Units units,
) {
  // By part of the day, as run4share names workouts.
  final parts = {
    'morning': l10n.reminderMorning,
    'lunch': l10n.reminderLunch,
    'afternoon': l10n.reminderAfternoon,
    'evening': l10n.reminderEvening,
    'night': l10n.reminderNight,
  };
  return ReminderTexts(
    channel: l10n.reminderTitle,
    sentences: {
      for (final sport in reminderSports)
        for (final MapEntry(key: part, value: words) in parts.entries) ...{
          '$sport.$part.distance': l10n.reminderWithDistance(
            sport,
            words,
            ReminderTexts.distanceMark,
          ),
          '$sport.$part.plain': l10n.reminderPlain(sport, words),
        },
    },
    metresPerUnit: units == Units.km ? 1000 : 1609.344,
    unit: units == Units.km ? 'km' : 'mi',
    decimal: NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP,
  );
}

/// Opens the workout of a tapped notification, also when the tap started
/// the app: copies it from the health source first if it isn't here yet.
/// Watched by the app's root widget.
final reminderOpenerProvider = Provider<void>((ref) {
  final service = ref.read(reminderServiceProvider);
  Future<void> open() async {
    final workoutId = await service.takeOpened();
    if (workoutId == null || !ref.mounted) return;
    ref.track(AnalyticsEvent.reminderOpen);
    // As tapping its card on Home does.
    ref.read(templateChoiceProvider.notifier).choose(null);
    final router = ref.read(routerProvider)..go(AppRoutes.activities);
    final hub = ref.read(healthConnectProvider.notifier);
    final repo = ref.read(activityRepositoryProvider);
    var activity = await repo.bySourceId(hub.source, workoutId);
    // Home may be syncing already; then wait for that one first.
    for (var i = 0;
        activity == null && i < 60 && ref.read(healthConnectProvider).syncing;
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    activity ??= await repo.bySourceId(hub.source, workoutId);
    if (activity == null) {
      await hub.sync();
      activity = await repo.bySourceId(hub.source, workoutId);
    }
    // Not found (deleted since): Home is the answer.
    if (activity == null || !ref.mounted) return;
    unawaited(router.push(AppRoutes.create(activityId: activity.id)));
  }

  final taps = service.opened.listen((_) => unawaited(_guard(open)));
  ref.onDispose(taps.cancel);
  unawaited(_guard(open));

  final reminders = ref.read(remindersProvider.notifier);
  void refresh() => unawaited(_guard(reminders.refresh));
  ref
    ..listen(unitsProvider, (_, __) => refresh())
    ..listen(languageProvider, (_, __) => refresh());
  final resumed = AppLifecycleListener(onResume: refresh);
  ref.onDispose(resumed.dispose);
  refresh();
});

/// Reminders never break the app.
Future<void> _guard(Future<void> Function() action) async {
  try {
    await action();
  } on Object catch (error) {
    debugPrint('Reminder: $error');
  }
}
