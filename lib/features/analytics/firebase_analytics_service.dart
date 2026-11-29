import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:run4share/features/analytics/analytics.dart';

/// Firebase Analytics and Crashlytics. Both start switched off (native
/// settings in Info.plist and AndroidManifest.xml) and only run after the
/// person allows it. No advertising ID, no ad personalisation.
class FirebaseAnalyticsService implements Analytics {
  FirebaseAnalyticsService({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
  })  : _analytics = analytics ?? FirebaseAnalytics.instance,
        _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;
  bool _enabled = false;

  @override
  Future<void> setEnabled({required bool enabled}) async {
    _enabled = enabled;
    await _analytics.setConsent(
      analyticsStorageConsentGranted: enabled,
      adStorageConsentGranted: false,
      adUserDataConsentGranted: false,
      adPersonalizationSignalsConsentGranted: false,
    );
    await _analytics.setAnalyticsCollectionEnabled(enabled);
    // Debug builds never report crashes: they'd only be ours.
    await _crashlytics.setCrashlyticsCollectionEnabled(
      enabled && !kDebugMode,
    );
  }

  @override
  void event(AnalyticsEvent event, [Map<String, Object>? parameters]) {
    if (!_enabled) return;
    unawaited(
      _analytics.logEvent(
        name: event.id,
        parameters: parameters == null || parameters.isEmpty
            ? null
            : {
                for (final MapEntry(:key, :value) in parameters.entries)
                  key: value is bool ? '$value' : value,
              },
      ),
    );
  }

  @override
  void screen(String name) {
    if (_enabled) unawaited(_analytics.logScreenView(screenName: name));
  }

  @override
  void userProperty(String name, String? value) {
    if (_enabled) {
      unawaited(_analytics.setUserProperty(name: name, value: value));
    }
  }

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {
    if (_enabled) {
      unawaited(_crashlytics.recordError(error, stack, fatal: fatal));
    }
  }
}
