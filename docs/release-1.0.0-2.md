# Release 1.0.0 (build 2): replace the approved build

Apple approved 1.0.0 (1) on 29 Nov 2026 but it was never released. This
build replaces it on both stores before anyone downloads 1.0.0 (1)
(Francisco, 4 Dec 2026). It holds everything since: phases 21–27,
analytics with consent, template pictures, 26 more templates, sport
filters and the route on a background.

- Version **1.0.0**, build **2** (`pubspec.yaml` `1.0.0+2`). Every later
  upload needs a higher build number.
- iPhone: `build/ios/archive/Runner.xcarchive` (signed in Xcode, below)
- Android: `build/app/outputs/bundle/release/app-release.aab`, signed
  with the upload key (SHA-256 `DE:8D:3E:29:…:B0:D7`)

Both were built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

## Why the privacy answers change

Build 1 collected nothing. Build 2 has **opt-in** usage analytics and
crash reports (Firebase), off until the user taps Allow. The stores'
privacy answers must say so **before** you submit, or review will reject
it. The answers are in `docs/firebase.md` (App Privacy and Data safety
sections). The public privacy policy already says so (main pushed on
4 Dec 2026).

## App Store Connect

1. **App Privacy** (left column): Edit, and answer as in
   `docs/firebase.md`: Product Interaction, Crash Data, Performance
   Data, Other Diagnostic Data, Device ID. All not linked to the user,
   not used for tracking. Publish the answers.
2. **Upload build 2** from Xcode (on 4 Dec 2026 Xcode had no Apple
   account signed in, so `flutter build ipa` could build the archive but
   not sign it for the App Store):
   - Xcode › Settings › Accounts › **+** › Apple ID: sign in with the
     developer account (team 6QKWH2VWD6).
   - Run `open build/ios/archive/Runner.xcarchive`: Organizer opens on
     the archive 1.0.0 (2).
   - **Distribute App** › **App Store Connect** › **Distribute**. Xcode
     makes the distribution certificate, signs and uploads.
   Processing takes 10–30 min; you get an email. (Optional: install it
   from TestFlight first.)
3. **Take back build 1**: open iOS App › 1.0. Its status is *Pending
   Developer Release*. Use the option on that page to cancel or reject
   this release (Apple labels it "Cancel This Release" / "Developer
   Reject"). The status becomes *Developer Rejected* and the page is
   editable again. Nothing goes on sale.
4. **Build** section on the 1.0 page: remove build 1 (the − next to it),
   then **Add Build** › build 2. Export compliance is already answered
   in the app (no non-exempt encryption).
5. **In-app purchase**: check that `run4share_pro` is still attached
   under *In-App Purchases and Subscriptions* on the version page. If it
   was approved already, nothing to do; if it went back to *Developer
   Action Needed*, attach it again.
6. **App Review Information › Notes**: add one line to the notes from
   `docs/app-review-notes.md`: *"Build 2 adds optional usage analytics
   and crash reports, asked once after the first save and off until the
   user allows it (Settings › Help improve run4share)."* The old screen
   recording still shows the main flow.
7. Screenshots and text can stay: they show features still in the app.
8. **Add for Review** › **Submit**. Version release stays *Manually
   release*. When approved, click **Release This Version**.

## Google Play Console

The closed test keeps running; uploading a new build to it does not
restart the 14 days.

1. **App content › Data safety**: Edit, answer as in `docs/firebase.md`
   (app interactions, crash logs, diagnostics: collected, not shared,
   optional, encrypted in transit). Submit.
2. **Testing › Closed testing** › your track › **Create new release**.
   Upload `app-release.aab` (versionCode 2). Release notes (en-US):

   > Templates now use their own pictures, 26 new templates for rides,
   > hikes, walks and workouts, a sport filter, and your route on a
   > background of your choice.

   **Next** › **Save** › **Send for review** (the update reaches
   testers once Google approves it, usually within a day).
3. When the 14 days end (about 10 Dec 2026), apply for production
   (`docs/google-play.md`, section 9) and promote this release.
