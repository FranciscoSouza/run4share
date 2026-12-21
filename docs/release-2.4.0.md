# Release 2.4.0 (build 7)

Phases 39–41: alignment guides with a haptic tap, Pilates (4 picture
templates, 2 videos), and the Text panel (your own words, calories and the
weekday). Francisco tried it on the iPhone (21 Dec 2026). Release scheduled
for **Friday 25 Dec 2026** (Francisco).

- Version **2.4.0**, build **7** (`pubspec.yaml` `2.4.0+7`,
  `AppInfo.version`). 2.4.0 matches the NEW tags and the What's new card
  (`whatsNewVersion`: thanks for the feedback, own text, guides, Pilates;
  its button opens Create).
- What's New: `store/app-store/metadata/<locale>/release_notes.txt` and
  `store/google-play/metadata/android/<locale>/changelogs/7.txt` (same
  text, five languages, under 500 characters). Thanks people for their
  feedback, then Pilates, guides, own text.
- Privacy answers: no change on either store. Text is typed and drawn on
  the phone; the fonts are bundled (SIL Open Font License, licences in
  `assets/fonts/`).

Built with:

```
flutter build ipa --release --dart-define-from-file=config/strava.json
flutter build appbundle --release --dart-define-from-file=config/strava.json
```

Before uploading, open the Android release build once on the Galaxy (R8
removed WorkManager's constructor in 2.2.0; debug builds don't show that).

## Releasing on Friday

Friday 25 Dec is Christmas Day. App Review keeps working over the holidays
but is often slower, so submit as early as possible this week. If a store
hasn't approved by Friday, the release simply waits for the approval.

### App Store Connect

1. Add Version **2.4.0**, paste What's New in the five languages (App Store
   Connect carries the last one over: replace it), pick Build 2.4.0 (7).
2. **Version Release:** *Automatically release this version after App
   Review, no earlier than* **25 Dec 2026, 09:00** (Francisco's time
   zone).
3. Add for Review › Submit.

### Google Play

1. **Publishing overview › Managed publishing: on** (before sending for
   review), so an approved update waits.
2. Production › Create new release › upload the AAB (build 7), release
   name 2.4.0, notes from `changelogs/7.txt`.
3. Send for review. On Friday, Publishing overview › **Publish changes**
   (Play can't take a date; it waits for this click).

## Instagram

Posts and reels for the update: `store/instagram/2.4.0/`. Posted only once
both stores show 2.4.0 (Francisco says when).
