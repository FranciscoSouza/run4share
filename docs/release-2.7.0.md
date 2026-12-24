# Release 2.7.0 (build 11)

The recap (phase 45): many workouts in one 10 second video or image, on
Home, in Create, and behind the Firebase switch `recap_enabled`
(`docs/firebase.md` says how to turn it off). Create and the recap screen
have more room. Francisco approved it on their iPhone on 24 Dec 2026, before
longer periods were locked without Pro and the month before was offered
until the third workout. Francisco approved the release notes too.

- Version **2.7.0**, build **11** (`pubspec.yaml` `2.7.0+11`,
  `AppInfo.version`). The recap's NEW tag and the What's new card
  (`whatsNewVersion`) are at 2.7.0.
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/11.txt` (same
  text, five languages, under 500 characters). App Store Connect carries
  the last one over: replace it.
- **Privacy policy:** new section "Turning features on and off". It goes
  public when `main` is pushed: before the release is out.
- **Google Play › Data safety:** Device or other IDs: required, add the
  purpose App functionality (Remote Config's installation ID).
- **App Store › App Privacy:** Device ID: add App Functionality.
- Store pictures: unchanged.

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

The Android build uses the Java in `~/.local/jdk-21` (set with `flutter
config --jdk-dir`). Close the project in Xcode first.

## Status

- 24 Dec 2026: `main` pushed (privacy policy public). Play: production, full
  rollout, all countries, en-US and pt-BR notes, with the Data safety change;
  sent for review. Managed publishing is on: once approved, someone has to
  press Publish changes in Publishing overview.
- 24 Dec 2026: App Store: version 2.7.0 made, What's New in five languages,
  automatic release, all users at once; App Privacy published (Device ID:
  App Functionality added). Build 11 submitted: Waiting for Review.
- 24 Dec 2026: App Privacy completed with Product Interaction and Coarse
  Location (Analytics, not linked, no tracking), agreed with Francisco.
- For the next Android release, Play's Data safety: Approximate location
  isn't ticked (`docs/firebase.md` asks for it), and Device or other IDs has
  the purpose Developer communications, which the app doesn't do. Not changed
  now: it could restart the review.
