import 'package:flutter/foundation.dart';

/// Links the app opens or shares. Kept here so they change in one place.
abstract final class AppLinks {
  /// Store page; shows "not found" until the app is published.
  static final Uri playStore = Uri.parse(
    'https://play.google.com/store/apps/details?id=com.run4share.app',
  );

  /// The App Store's numeric app ID (App Store Connect › App Information ›
  /// Apple ID). Null until the app exists there; while null, Rate and
  /// Invite are hidden on iPhone (docs/app-store.md).
  static const String? appStoreId = null;

  /// App Store page; shows "not found" until the app is published.
  static Uri? get appStore => appStoreId == null
      ? null
      : Uri.parse('https://apps.apple.com/app/id$appStoreId');

  /// The store page for the phone's platform: Apple never sees a Play link
  /// and Android never sees an App Store one. Null when not known yet.
  static Uri? storePage(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? appStore : playStore;

  /// The privacy policy on GitHub Pages: docs/privacy/index.html, built
  /// from docs/privacy-policy.md by tool/policy/build_policy.py. The same
  /// URL goes to Google Play, Health Connect and Strava.
  static final Uri privacyPolicy = Uri.parse(
    'https://franciscosouza.github.io/run4share/privacy/',
  );

  /// "Send feedback instead": a new GitHub issue, pre-titled.
  static Uri feedback({required String version}) => Uri.https(
        'github.com',
        '/FranciscoSouza/run4share/issues/new',
        {'title': 'Feedback', 'body': '\n\n---\nrun4share $version'},
      );
}
