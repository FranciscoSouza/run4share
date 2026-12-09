# Release 2.0.0 (build 4)

Everything on `phase-29-video` since 1.0.1 (3): video templates (29, drawn
by the app), your own video with stats, Motion (count up, fade in) on
videos and photos, Surface (painted / light stickers, tilt, turn) and
Depth (stickers behind you). Francisco checked it on both phones on
9 Dec 2026.

- Version **2.0.0**, build **4** (`pubspec.yaml` `2.0.0+4`,
  `AppInfo.version`), as `docs/v2_plan.md` planned.
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/4.txt` (same
  text, five languages, under 500 characters).

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

## Privacy answers

- **Google Play, Data safety:** Depth uses ML Kit on Android, which sends
  Google diagnostics the app can't turn off. Before this release, mark
  **Device or other IDs** and **Diagnostics** as required (not optional),
  purpose Analytics (`docs/firebase.md`).
- **App Store, App Privacy:** no change (Depth uses Apple's Vision, on the
  phone).
- Privacy policy (picked clips, ML Kit) goes public when this reaches
  `main`.

## App Store Connect

Add Version **2.0.0**, What's New in five languages, Build 2.0.0 (4),
manual release, Add for Review › Submit.

## Google Play Console

Production › Create new release › upload `app-release.aab`
(versionCode 4, 2.0.0), release notes from `changelogs/4.txt`, Send for
review.
