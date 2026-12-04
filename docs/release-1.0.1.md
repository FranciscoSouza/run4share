# Release 1.0.1 (build 3)

Apple approved 1.0.0 (1) on 29 Nov 2026. Francisco wanted it replaced by
everything since (phases 21–27, analytics with consent, template
pictures, 26 more templates, sport filters, the route on a background).
App Store Connect offered no way to take back an approved build (no
Cancel / Developer Reject on the *Pending Developer Release* page, 4 Dec
2026), and a build's version must match the App Store version, so:
release 1.0 (1), then ship this as the 1.0.1 update. 1.0.0 (2) was
uploaded too and only serves TestFlight.

- Version **1.0.1**, build **3** (`pubspec.yaml` `1.0.1+3`,
  `AppInfo.version`). Every later upload needs a higher build number.
- iPhone: uploaded to App Store Connect from this Mac on 4 Dec 2026
  (`xcodebuild -exportArchive` with destination `upload`; Xcode signed
  in to the developer account).
- Android: `build/app/outputs/bundle/release/app-release.aab`, signed
  with the upload key (SHA-256 `DE:8D:3E:29:…:B0:D7`).

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

## Why the privacy answers change

1.0 (1) collected nothing. 1.0.1 has **opt-in** usage analytics and
crash reports (Firebase), off until the user taps Allow. The stores'
privacy answers must say so **before** you submit, or review will reject
it. The answers are in `docs/firebase.md` (App Privacy and Data safety
sections). The public privacy policy already says so (main pushed on
4 Dec 2026).

## App Store Connect

1. **App Privacy**: done 4 Dec 2026 (answers in `docs/firebase.md`).
2. **Release 1.0**: Distribution › iOS App › 1.0 › **Release This
   Version**. Build 1 goes on sale.
3. **New version**: once 1.0 shows *Ready for Distribution*, click **+**
   next to iOS App (Add Version), version **1.0.1**.
4. On the 1.0.1 page:
   - **What's New in This Version** (all five languages, from
     `store/app-store/metadata/<locale>/release_notes.txt`).
   - **Build**: Add Build › **1.0.1 (3)**.
   - **App Review Information › Notes**: add *"This update adds optional
     usage analytics and crash reports, asked once after the first save
     and off until the user allows it (Settings › Help improve
     run4share)."*
   - Version release: **Manually release this version**.
5. **Add for Review** › **Submit**. When approved, **Release This
   Version**.

TestFlight: build 3 reaches internal testers automatically; add it to
the external group (TestFlight › the group › Builds › +).

## Google Play Console

The closed test keeps running; uploading a new build to it does not
restart the 14 days. Play never got build 2, so 3 is the next upload.

1. **App content › Data safety**: Edit, answer as in `docs/firebase.md`
   (app interactions, crash logs, diagnostics: collected, not shared,
   optional, encrypted in transit). Submit.
2. **Testing › Closed testing** › your track › **Create new release**.
   Upload `app-release.aab` (versionCode 3, version 1.0.1). Release notes (en-US):

   > Templates now use their own pictures, 26 new templates for rides,
   > hikes, walks and workouts, a sport filter, and your route on a
   > background of your choice.

   **Next** › **Save** › **Send for review** (the update reaches
   testers once Google approves it, usually within a day).
3. When the 14 days end (about 10 Dec 2026), apply for production
   (`docs/google-play.md`, section 9) and promote this release.
