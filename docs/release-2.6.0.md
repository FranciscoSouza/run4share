# Release 2.6.0 (build 10)

Alignment guides with a haptic tap, Pilates (4 picture templates, 2
videos) and the Text panel (your own words, calories and the weekday):
phases 42–44. They were built in another session on top of 2.3.0 and
called 2.4.0 (7) there; this release combines them with 2.4.0 and 2.5.0
(route frames, Add to Strava, app icons, photo zoom, Flutter 3.50.3).
Francisco tried phases 42–44 on the iPhone on 21 Dec 2026, before the
combination. Release planned for **Friday 25 Dec 2026** (Francisco).

- Version **2.6.0**, build **10** (`pubspec.yaml` `2.6.0+10`,
  `AppInfo.version`). The NEW tags for Pilates and Text and the What's
  new card (`whatsNewVersion`) are at 2.6.0.
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/10.txt` (same
  text, five languages, under 500 characters, in the app's own voice).
  App Store Connect carries the last one over: replace it.
- Privacy answers: no change on either store. Text is typed and drawn on
  the phone; the fonts are bundled (SIL Open Font License, licences in
  `assets/fonts/`).
- Store pictures: unchanged.

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

Close the project in Xcode first: with it open, `flutter build ipa` waits
for ever at "Running Xcode build".

Before uploading, open the Android release build once on the Galaxy (R8
removed WorkManager's constructor in 2.2.0; debug builds don't show that).

## App Store

App Store Connect takes one version in review at a time, and 2.5.0 (9)
was still waiting for review on 21 Dec. Either wait until 2.5.0 is
approved, or remove 2.5.0 from review and send 2.6.0 instead (it contains
everything 2.5.0 has).

1. Add Version **2.6.0**, paste What's New in the five languages, pick
   Build 2.6.0 (10).
2. **Version Release:** *Automatically release this version after App
   Review, no earlier than* **25 Dec 2026, 09:00** (Francisco's time
   zone).
3. Add for Review › Submit.

## Google Play

2.5.0 (8) is live; nothing is in review.

1. **Publishing overview › Managed publishing: on** (before sending for
   review), so an approved update waits.
2. Production › Create new release › upload the AAB (build 10), release
   name 2.6.0, notes from `changelogs/10.txt` (en-US and pt-BR).
3. Send for review. On Friday, Publishing overview › **Publish changes**
   (Play can't take a date; it waits for this click).

Friday 25 Dec is Christmas Day: reviews are often slower, so submit as
early as possible. If a store hasn't approved by Friday, the release waits
for the approval.

## Instagram

Posts and reels for this update: `store/instagram/2.4.0/` (the folder kept
the other session's version number). Posted only once both stores show
2.6.0 (Francisco says when). The pictures and the captions in its README
still say "run4share 2.4": change the two `version:` lines in
`tool/store/render_instagram_test.dart` and render them again first.
