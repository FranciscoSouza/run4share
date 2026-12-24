# Firebase (analytics and crash reports): setup

_29 Nov 2026 · phase 22 · free Spark plan, no card needed_

The app is ready for Firebase but runs without it until the project is
connected: `lib/firebase_options.dart` is a placeholder, and `main()`
carries on without analytics when it can't start Firebase.

**Connected (29 Nov 2026):** project `run4share-e30dc` (account
run4share.app@gmail.com). Android app
`1:360120222666:android:dd87297455935880540533`, iOS app
`1:360120222666:ios:ee8d7c083f9ce541540533`. flutterfire_cli must be 1.5
or later (1.0 can't edit `build.gradle.kts`); `firebase.json` records the
setup and Xcode gained a phase that uploads Crashlytics symbols.

## 1. Create the project (Francisco, in the browser)

1. Go to <https://console.firebase.google.com> › **Create a project**.
2. Name: `run4share`. Firebase may add a suffix to the ID, e.g. `run4share-1a2b3`.
3. **Google Analytics: on.** Create a new Analytics account named `run4share`. Location: **United Kingdom**. Accept the Google Analytics terms.
4. In the **data sharing** settings, untick everything (Google products and services, benchmarking, technical support, account specialists). None is needed.
5. Finish. You don't need to add apps by hand: step 3 does it.

Then in **Google Analytics › Admin › Data collection and modification › Data retention**, set **Event data retention** to **14 months**, the period the privacy policy states. Leave **Google signals off**.

## 2. Log in on the Mac (Francisco, in Terminal)

The `firebase` command in `/usr/local/bin` is an Intel build that doesn't run on this Mac. Use the one installed under the local Node instead:

```bash
export PATH=~/.local/node/bin:~/.pub-cache/bin:$PATH
```

```bash
firebase login
```

A browser window opens. Sign in with the Google account that owns the project.

## 3. Connect the app (Claude Code)

Tell Claude Code the project ID. It runs:

```bash
flutterfire configure --project=<project-id> --platforms=android,ios --android-package-name=com.run4share.app --ios-bundle-id=com.run4share.app --yes
```

That registers both apps in the project and writes:
- `lib/firebase_options.dart`, replacing the placeholder;
- `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`;
- the Google Services and Crashlytics Gradle plugins.

These files identify the project but aren't secrets: Firebase's API keys are public identifiers, protected by the project's rules. They're committed.

## 4. Check it works

Collection stays off until someone answers **Allow** on the sheet shown once after their first image saved to Photos, or turns on **Settings › Help improve run4share**.
- **Debug builds:** turn on DebugView, then turn the Settings switch on and open some screens. They appear in Firebase › Analytics › **DebugView** within seconds.
  - Android: `adb shell setprop debug.firebase.analytics.app com.run4share.app`
  - iPhone: run with the `-FIRDebugEnabled` launch argument.
- **Release builds:** events show in the normal reports after a few hours. Crashlytics only reports from release builds.

## 5. Store forms to update before v2 ships (phase 28)

**App Store Connect › App Privacy.** It changes from "Data Not Collected". For each type below, answer **not linked to the user** and **not used for tracking**, with purpose **Analytics** (and **App Functionality** for crash data):
- Usage Data › **Product Interaction**
- Diagnostics › **Crash Data**, **Performance Data**, **Other Diagnostic Data**
- Identifiers › **Device ID** (Firebase's app instance ID)
- Location › **Coarse Location** (Google derives it from the IP address)

**Google Play › App content › Data safety:**
- Data is collected; it's **encrypted in transit**; users can **request deletion** (by email).
- App activity › **App interactions**: collected, not shared, **optional**, purpose Analytics.
- App info and performance › **Crash logs** and **Diagnostics**: collected, not shared, optional, purposes Analytics and App functionality.
- Device or other IDs › **Device or other IDs** (Firebase's app instance ID): collected, not shared, optional, purpose Analytics. Matches Device ID on the App Store.
- Device or other IDs: collected, not shared, optional, purpose Analytics.
- Location › Approximate location: collected, not shared, optional, purpose Analytics.
- **ML Kit (Depth, Android only):** Google's SDK sends diagnostics and usage data (device and app info, device or installation identifiers, performance, error codes; never the picture), and the app can't turn it off. So from the first Android release with Depth, **Device or other IDs** and **Diagnostics** are *not* optional any more: mark them as required, purpose Analytics. Source: https://developers.google.com/ml-kit/android-data-disclosure
- **Advertising ID: No.** The manifest removes `AD_ID`; check the release bundle as in phase 20.

**Privacy policy:** `docs/privacy-policy.md` is already updated (section *Usage and crash reports*). Its public page updates when the v2 branch reaches `main`, so merge it to `main` only when v2 is released.

## Turning the recap off (Remote Config)

The recap (many workouts in one video or image) can be turned off for everyone without a release, for example when Strava's request limit is reached:

1. Open https://console.firebase.google.com/project/run4share-e30dc/config
2. Edit `recap_enabled` (Boolean) and set its default value to `false`.
3. Press **Publish changes**. Nothing happens before that.

Phones with the app open are told within seconds; the others when the app is next opened or brought back to the screen (at most 15 minutes later). A phone without a connection keeps the last value it got. While it's off, the recap disappears from Create and the Pro screen, its page says it's taking a short break, and nothing is asked of Strava for it. Videos already made stay in My Creations. Set it back to `true` the same way.

The code is `lib/features/remote/remote_flags.dart`; without an answer from Firebase a feature is on. This works whatever the person answered about usage reports.

**Store forms, with the first release that has it:** Remote Config sends a Firebase installation ID, not only from people who allowed usage reports. On Google Play, **Device or other IDs** is then required rather than optional, with purpose App functionality added; on the App Store, add **App Functionality** to **Device ID**.

## What the app sends

See `AnalyticsEvent` in `lib/features/analytics/analytics.dart` for every event.
- Screen names are the route paths without IDs (e.g. `create/photo`).
- The user properties are `is_pro`, `sources`, `units` and `app_language`.
- Workout values never go. A test enforces this: `FakeAnalytics` fails any test whose event carries a parameter outside its allowed list.
