# Release 2.3.0 (build 6)

iPhone Duo layouts (phase 38) and the new store pictures. 2.2.0 (5) is live
on both stores (checked 15 Dec 2026).

- Version **2.3.0**, build **6** (`pubspec.yaml`, `AppInfo.version`).
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` (iPhone
  Duo) and `store/google-play/metadata/android/<locale>/changelogs/6.txt`.
- Privacy answers: no change on either store.
- Store pictures, seven per language, drawn from the app:
  `tool/store/render_pieces_test.dart`, then `tool/store/make_store_set.py`.
  `tool/store/render_preview_test.dart` draws a preview video (a draft:
  Apple wants recordings of the app itself, so it isn't submitted).

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```
