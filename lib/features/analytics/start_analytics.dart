import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/analytics/firebase_analytics_service.dart';
import 'package:run4share/firebase_options.dart';

/// Starts Firebase and sets collection to the saved answer ([consent] null
/// or false: off). Without a Firebase project (the placeholder options)
/// or if anything fails, the app runs on without analytics.
Future<Analytics> startAnalytics({required bool? consent}) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final analytics = FirebaseAnalyticsService();
    await analytics.setEnabled(enabled: consent ?? false);
    return analytics;
  } on Object catch (error) {
    debugPrint('Analytics off: $error');
    return const NoAnalytics();
  }
}
