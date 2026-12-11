import 'package:flutter/foundation.dart';

/// Links the app opens or shares. Kept here so they change in one place.
abstract final class AppLinks {
  /// Store page; shows "not found" until the app is published.
  static final Uri playStore = Uri.parse(
    'https://play.google.com/store/apps/details?id=com.run4share.app',
  );

  /// The App Store's numeric app ID (App Store Connect › App Information ›
  /// Apple ID).
  static const String appStoreId = '6840551673';

  /// App Store page; shows "not found" until the app is published.
  static final Uri appStore = Uri.parse(
    'https://apps.apple.com/app/id$appStoreId',
  );

  /// The store page for the phone's platform: Apple never sees a Play link
  /// and Android never sees an App Store one.
  static Uri storePage(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? appStore : playStore;

  /// The privacy policy on GitHub Pages: docs/privacy/index.html, built
  /// from docs/privacy-policy.md by tool/policy/build_policy.py. The same
  /// URL goes to Google Play, Health Connect and Strava.
  static final Uri privacyPolicy = Uri.parse(
    'https://franciscosouza.github.io/run4share/privacy/',
  );

  static const String email = 'run4share.app@gmail.com';

  /// "Contact us": an email to run4share. Spaces as %20: mail apps show a
  /// plus sign as it is.
  static Uri contact({required String subject, required String body}) => Uri(
        scheme: 'mailto',
        path: email,
        query: 'subject=${Uri.encodeComponent(subject)}'
            '&body=${Uri.encodeComponent(body)}',
      );
}
