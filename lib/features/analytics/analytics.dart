import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/data/database.dart';

/// What the app counts (phase 22, `docs/v2_plan.md`). Names go to
/// Firebase in snake_case: `templateOpen` → `template_open`.
///
/// Never workout values (distance, pace, heart rate, route, names) or
/// photos: Apple (5.1.3) and Health Connect forbid health data in
/// analytics. Parameters say what was done, not what the activity was.
enum AnalyticsEvent {
  onboardingPage,
  onboardingDone,
  onboardingSeePro,
  whatsNew,
  analyticsAsked,
  sourceConnect,
  sourceConnected,
  sourceFailed,
  sourceDisconnect,
  syncDone,
  scrollToTop,
  templateOpen,
  templateUse,
  activityOpen,
  createOpen,
  createChoice,
  activityAddManual,
  activityEdit,
  activityDelete,
  photoPicked,
  videoPicked,
  videoMotion,
  formatChosen,
  editorOpen,
  themeChosen,
  stickerAdded,
  stickerRemoved,
  photoEffect,
  photoReplaced,
  depth,
  routeOpen,
  routePrivacy,
  reminder,
  reminderOpen,
  editorUndo,
  contactOpen,
  sportFilter,
  stickerStyle,
  shareOpen,
  export,
  exportFailed,
  stravaSteps,
  appIcon,
  proGate,
  purchaseStart,
  purchaseDone,
  purchaseFailed,
  restore,
  creationShareAgain,
  creationEditAgain,
  creationDelete,
  rateTap,
  ratePrompt,
  inviteCopy,
  inviteShare,
  languageOpen,
  privacyOpen,
  introReplay,
  newBadgeSeen,
  newItemUsed;

  /// The name Firebase gets.
  String get id => name.replaceAllMapped(
        RegExp('[A-Z]'),
        (m) => '_${m[0]!.toLowerCase()}',
      );
}

/// Counts what people do in the app, once they've said yes.
abstract class Analytics {
  /// Turns collection (analytics and crash reports) on or off.
  Future<void> setEnabled({required bool enabled});

  void event(AnalyticsEvent event, [Map<String, Object> parameters]);

  void screen(String name);

  void userProperty(String name, String? value);

  void recordError(Object error, StackTrace? stack, {bool fatal = false});
}

/// Sends nothing: tests, and builds without a Firebase project.
class NoAnalytics implements Analytics {
  const NoAnalytics();

  @override
  Future<void> setEnabled({required bool enabled}) async {}

  @override
  void event(AnalyticsEvent event, [Map<String, Object>? parameters]) {}

  @override
  void screen(String name) {}

  @override
  void userProperty(String name, String? value) {}

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {}
}

/// The service in use; `main()` puts Firebase's here when it's set up.
final analyticsProvider = Provider<Analytics>((ref) => const NoAnalytics());

/// Shorthand for providers: `ref.track(AnalyticsEvent.syncDone, {...})`.
extension TrackRef on Ref {
  void track(
    AnalyticsEvent event, [
    Map<String, Object> parameters = const {},
  ]) =>
      read(analyticsProvider).event(event, parameters);
}

/// Shorthand for widgets: `ref.track(AnalyticsEvent.export, {...})`.
extension TrackWidgetRef on WidgetRef {
  void track(
    AnalyticsEvent event, [
    Map<String, Object> parameters = const {},
  ]) =>
      read(analyticsProvider).event(event, parameters);
}

/// The answer to "Help improve run4share?": null not asked yet.
const analyticsConsentPreference = 'analytics.consent';

/// Read in `main()` before the first frame.
final analyticsConsentAtLaunchProvider = Provider<bool?>((ref) => null);

final analyticsConsentProvider =
    NotifierProvider<AnalyticsConsent, bool?>(AnalyticsConsent.new);

/// Off until the person says yes (UK/EU rules: consent first).
class AnalyticsConsent extends Notifier<bool?> {
  @override
  bool? build() => ref.read(analyticsConsentAtLaunchProvider);

  Future<void> answer({required bool allow}) async {
    final asked = state == null;
    state = allow;
    final analytics = ref.read(analyticsProvider);
    await analytics.setEnabled(enabled: allow);
    // Only counted once it's allowed, so only yeses are ever seen.
    if (asked && allow) {
      analytics.event(AnalyticsEvent.analyticsAsked, {'answer': 'allow'});
    }
    await ref
        .read(appDatabaseProvider)
        .writePreference(analyticsConsentPreference, '$allow');
  }
}

/// Preference text to answer: 'true', 'false', or null when not asked.
bool? parseConsent(String? value) => switch (value) {
      'true' => true,
      'false' => false,
      _ => null,
    };

/// A route's path as a screen name: `/create/:activityId/photo` →
/// `create/photo`. Parameters (IDs) are left out.
String screenName(String fullPath) {
  final parts = [
    for (final part in fullPath.split('/'))
      if (part.isNotEmpty && !part.startsWith(':')) part,
  ];
  return parts.isEmpty ? 'root' : parts.join('/');
}
