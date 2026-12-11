# Release 2.2.0 (build 5)

Everything on `phase-33-privacy-fixes` since 2.0.0 (4): hidden route ends,
undo and redo, contact by email (33); pet and gear templates (34); map video
(35); workout reminders (36); new welcome, What's new card, Create screen
(37); the Android release crash fix. Francisco checked it on both phones on
11 Dec 2026.

- Version **2.2.0**, build **5** (`pubspec.yaml` `2.2.0+5`,
  `AppInfo.version`). 2.2.0 matches the What's new card and the NEW tags.
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/5.txt` (same
  text, five languages, under 500 characters).

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

## Order matters

1. **Privacy policy public first.** Its *Workout reminders* section is on
   this branch only. Fast-forward `main` to this branch and push; GitHub
   Pages then publishes https://franciscosouza.github.io/run4share/privacy/
   within a few minutes. Check the page shows *Workout reminders*.
2. **Google Play, Health Connect declaration** (Policy › App content ›
   Health Connect permissions): add **READ_HEALTH_DATA_IN_BACKGROUND** with
   this reason, or Google refuses the update:

   > Optional, off by default: when the user turns on workout reminders,
   > the app notices a new workout and shows one notification on the phone
   > saying it is ready to share. Data is read on the device only, never
   > uploaded, never used for ads.

   Google may ask for a short screen recording: Settings › Workout
   reminders › the permissions › a notification › tapping it opens the
   workout.
3. Then upload and submit on both stores (below).

## Privacy answers

- **Google Play, Data safety:** no change. Reminders read Health Connect on
  the phone and show a notification made on the phone; nothing is sent.
- **App Store, App Privacy:** no change, for the same reason.
- **Notifications:** asked only after the person says yes to reminders, on
  both platforms.

## App Store Connect

Add Version **2.2.0**, What's New in five languages, Build 2.2.0 (5),
Add for Review › Submit. Release on approval was set to automatic for 2.0.0;
check it's what you want for this one.

The app now uses HealthKit background delivery (entitlement
`com.apple.developer.healthkit.background-delivery`, already in
`Runner.entitlements`; automatic signing adds it to the profile). If App
Review asks, the note: *Background delivery is used only for optional
workout reminders, off by default: when a new workout reaches Apple Health,
run4share shows one local notification that it is ready to share. Nothing
leaves the iPhone.*

## Google Play Console

Production › Create new release › upload `app-release.aab` (versionCode 5,
2.2.0), release notes from `changelogs/5.txt` (en-US and pt-BR are the
Play listing's languages), Send for review.
