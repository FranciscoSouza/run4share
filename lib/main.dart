import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/error_view.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/analytics/start_analytics.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/lab/lab.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/news/whats_new.dart';
import 'package:run4share/features/onboarding/onboarding.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/reminders/reminders.dart';
import 'package:run4share/features/remote/remote_flags.dart';
import 'package:run4share/features/settings/language.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/strava/strava_session_store.dart';
import 'package:run4share/features/video/leftover_clips.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  useAndroidPhotoPicker();
  // Portrait only (Francisco, 18 Nov 2026); also set natively, so the
  // splash doesn't rotate either.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final db = AppDatabase();
  final onboardingDone = await onboardingAlreadyDone(db);
  // Done only because data exists (an update): remember it, so next time
  // it's a single read.
  if (onboardingDone &&
      await db.readPreference(onboardingPreference) != 'true') {
    await db.writePreference(onboardingPreference, 'true');
  }
  // Before anything reads the saved login or the test switches. A failure
  // here must not keep the app from opening.
  if (!onboardingDone) {
    try {
      await forgetEarlierInstall(SecureStravaSessionStore(), SecureLabStore());
    } on Object catch (error) {
      debugPrint('Earlier install not forgotten: $error');
    }
  }
  // Read before the first frame so the app starts with saved settings.
  final units =
      Units.values.asNameMap()[await db.readPreference(unitsPreference)] ??
          Units.km;
  final stravaDemo = labVisible && await SecureLabStore().readStravaDemo();
  final language = savedLanguage(await db.readPreference(languagePreference));
  final pro = await db.readPreference(proPreference) == 'true';
  final healthConnect = await HealthConnectSync.wasConnected(db);
  final reminders = await db.readPreference(remindersPreference) == 'true';
  final pretendPro = labVisible && await SecureLabStore().readPretendPro();
  // Photo copies no creation uses (picked, never saved): a one-off sweep.
  unawaited(
    CreationRepository(db, appCreationsFolder, appPhotosFolder)
        .forgetUnusedPhotos(),
  );
  await forgetPickedClips();
  final consent = parseConsent(
    await db.readPreference(analyticsConsentPreference),
  );
  final analytics = await startAnalytics(consent: consent);
  errorReporter = analytics;
  final remoteFlags = await startRemoteFlags();
  final newItems = NewItemsRecord.parse(
    await db.readPreference(newItemsPreference),
  );
  final whatsNew = showWhatsNew(
    onboardingDone: onboardingDone,
    seen: await db.readPreference(whatsNewPreference),
  );
  final routePrivacy = RoutePrivacy.parse(
    await db.readPreference(routePrivacyPreference),
  );
  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        unitsAtLaunchProvider.overrideWithValue(units),
        stravaDemoAtLaunchProvider.overrideWithValue(stravaDemo),
        languageAtLaunchProvider.overrideWithValue(language),
        proAtLaunchProvider.overrideWithValue(pro),
        healthConnectAtLaunchProvider.overrideWithValue(healthConnect),
        remindersAtLaunchProvider.overrideWithValue(reminders),
        pretendProAtLaunchProvider.overrideWithValue(pretendPro),
        onboardingDoneAtLaunchProvider.overrideWithValue(onboardingDone),
        analyticsProvider.overrideWithValue(analytics),
        remoteFlagsProvider.overrideWithValue(remoteFlags),
        analyticsConsentAtLaunchProvider.overrideWithValue(consent),
        newItemsAtLaunchProvider.overrideWithValue(newItems),
        whatsNewAtLaunchProvider.overrideWithValue(whatsNew),
        routePrivacyAtLaunchProvider.overrideWithValue(routePrivacy),
      ],
      child: const App(),
    ),
  );
}
