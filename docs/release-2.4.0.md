# Release 2.4.0 (build 7)

Add to Strava (phase 40) and route frames (phase 39). 2.3.0 (6) is live on
Google Play (checked 18 Dec 2026).

- Version **2.4.0**, build **7** (`pubspec.yaml`, `AppInfo.version`). The
  NEW tag on Add to Strava is keyed to 2.4.0.
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/7.txt` (same
  text, under 500 characters).
- Privacy answers: no change. Add to Strava sends nothing to Strava: it
  saves to Photos and opens a link.
- Store pictures: unchanged.

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```
