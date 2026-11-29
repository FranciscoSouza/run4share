import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/language.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/strava/strava_connection.dart';

/// Keeps the analytics user properties current: Pro or not, connected
/// sources, units and the app's language. Watched by the app's root, so it
/// runs whenever one of them changes (and again after consent is given).
final analyticsUserPropertiesProvider = Provider<void>((ref) {
  if (ref.watch(analyticsConsentProvider) != true) return;
  final analytics = ref.read(analyticsProvider);
  final sources = [
    if (ref.watch(stravaConnectionProvider).value != null) 'strava',
    if (ref.watch(healthConnectProvider).connected) 'health',
  ];
  analytics
    ..userProperty('is_pro', '${ref.watch(isProProvider)}')
    ..userProperty('sources', sources.isEmpty ? 'none' : sources.join('+'))
    ..userProperty('units', ref.watch(unitsProvider).name)
    ..userProperty(
      'app_language',
      ref.watch(languageProvider)?.languageCode ?? 'phone',
    );
});
