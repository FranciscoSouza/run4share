# Release 2.5.0 (build 8)

App icons and photo zoom in map videos (phase 41), and Add to Strava on
the map video's Share screen, which 2.4.0 missed.

- Version **2.5.0**, build **8** (`pubspec.yaml`, `AppInfo.version`).
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/8.txt` (same
  text, under 500 characters). App Store Connect carries the last text
  over: replace it in all five languages.
- Privacy answers: no change. The chosen icon's name goes to analytics,
  only with consent, as other choices do.
- Store pictures: unchanged.
- App Store: a new version can only be created once 2.4.0 is out of
  review. Google Play: sending 2.5.0 replaces a 2.4.0 still in review.
- Android: the launcher entry moved to activity aliases. Updating may move
  or remove a pinned home screen icon once.

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

Uploads, by hand:

- iPhone: Transporter with `build/ios/ipa/run4share.ipa`, or the
  `xcodebuild` command in `docs/release-2.4.0.md`.
- Android: `build/app/outputs/bundle/release/app-release.aab` in Play
  Console › Production › Create new release.
