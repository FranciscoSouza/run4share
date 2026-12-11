import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/lab/lab.dart';
import 'package:run4share/features/news/whats_new.dart';
import 'package:run4share/features/strava/strava_session_store.dart';

/// Set once the introduction was finished or skipped.
const onboardingPreference = 'onboarding.done';

/// Whether the introduction was already done when the app started; read
/// in `main()` before the first frame.
final onboardingDoneAtLaunchProvider = Provider<bool>((ref) => false);

final onboardingDoneProvider = NotifierProvider<OnboardingDone, bool>(
  OnboardingDone.new,
);

class OnboardingDone extends Notifier<bool> {
  @override
  bool build() => ref.watch(onboardingDoneAtLaunchProvider);

  Future<void> complete() async {
    final first = !state;
    state = true;
    await ref
        .read(appDatabaseProvider)
        .writePreference(onboardingPreference, 'true');
    // A new user has just seen it all: no "What's new" card next time.
    if (first) await ref.read(whatsNewProvider.notifier).close();
  }
}

/// True when the introduction shouldn't show: it was done, or this isn't
/// a first launch (activities or creations already exist: people updating
/// the app never see it).
///
/// A saved Strava login doesn't count: the iPhone keeps those when an app is
/// deleted, so it made a fresh install look like an update.
Future<bool> onboardingAlreadyDone(AppDatabase db) async {
  if (await db.readPreference(onboardingPreference) == 'true') return true;
  if (await ActivityRepository(db).any()) return true;
  final creation = await (db.select(db.creations)..limit(1)).getSingleOrNull();
  return creation != null;
}

/// On a first launch: erases what the iPhone kept from an earlier install,
/// so deleting the app really forgets the Strava login.
Future<void> forgetEarlierInstall(
  StravaSessionStore strava,
  LabStore lab,
) async {
  await strava.clear();
  await lab.writeStravaDemo(enabled: false);
  await lab.writePretendPro(enabled: false);
}
