# run4share: notes for Claude Code

run4share is a Flutter app (iOS and Android) that turns workout stats into
shareable images: connect Strava, pick an activity, pick a gallery photo,
crop to 9:16 / 4:5 / 1:1, place and style stat stickers by theme, then save
or share to Instagram.

## Where things are

- `design/`: the final design, 34 PNG artboards. `Foundations.png` holds the
  colour, type, icon and component tokens. Treat the PNGs as the source of
  truth for layout and look.
- `lib/app/theme/`: colour, type, spacing tokens and the light/dark
  `ThemeData`, already written from `Foundations.png`.
- `tool/setup.sh`: one-off setup. It downloads the fonts, runs
  `flutter create` for android/ios, adds the packages with `flutter pub add`,
  then runs gen-l10n, analyze and test.
- `pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`: written. Third-party
  packages are added by `tool/setup.sh`, not pinned by hand.

## Phase plan

0 foundations → 1 Strava → 2 home/activities → 3 photo/crop →
4a editor core → 4b sticker controls → 5 share/My Creations →
6 settings/languages → 7 hardening/release → 8a Pro stickers (labels,
time, phrases, stamps) → 8b Pro data stickers (shoe, route, charts) →
9 Health Connect source → 10 Apple Health + iOS → 11 real activity
charts → 12 Pro themes → 13 Pro templates → 14 onboarding → 15 chart extremes → 16 Home templates → 17 photo effects + copy sticker → 18 release
prep → 19 form pickers + Strava photos → 20 Health Connect fix,
compact Home, portrait, Play readiness.
Each phase ends with an Android build that Francisco confirms on his phone.

**Phase 0 status:** code done (router with two-tab shell + Settings, ARB
files for en/pt/es/fr/de, shared widgets in `lib/shared/widgets/`, static
Home · no source, My Creations empty state, Settings, tests, CI in
`.github/workflows/ci.yml`). Confirmed on Francisco's phone (Galaxy S22,
Android 16) on 15 Nov 2026.

Notes from phase 0:
- Material is imported only through `lib/app/material.dart`. Flutter 3.47+
  deprecates `flutter/material.dart` for the `material_ui` package, but
  go_router 17 still uses the old library, so switching now would split
  Theme/localisations. Switch that one file when the stack has moved.
- Icons: Lucide (`lucide_icons_flutter`, regular weight), all named in
  `lib/app/app_icons.dart`.
- Popular-template tiles on Home are gradient placeholders until themes
  exist (phase 4a). The My Creations empty state has no artboard; it was
  built from the same tokens.
- `android/` Gradle files were brought up to the Flutter 3.50 template
  (Gradle 9.5, AGP 9.3.1); `applicationId` kept as `com.run4share.app`.
- The design's Portuguese Home artboard is European Portuguese ("As tuas
  atividades"); the ARB follows the decision below (Brazilian).

**Phase 1 status (Strava):** confirmed on Francisco's phone on 15 Nov 2026
with Laboratory demo data; never tried against real Strava (no API
credentials yet). Connect screen (`/connect/strava`), OAuth via flutter_web_auth_2
to `run4share://localhost`, session in flutter_secure_storage, refresh
5 min before expiry, disconnect revokes on Strava, Settings and Home show
the connection, Home lists the latest 30 activities (interim; phase 2
adds caching, paging, manual activities).
- Token exchange: Cloudflare Worker in `server/strava-token/` (deploy
  steps in its README). Client ID and secret are Worker secrets.
- App config: `--dart-define-from-file=config/strava.json` (gitignored;
  copy `config/strava.example.json`). VS Code launch.json passes it.
- Strava API app must have Authorization Callback Domain `localhost`.
- No Strava API credentials yet (Strava API access is now paid). Until
  then use Settings → Laboratory → "Strava demo data": the same connect
  flow, a demo athlete and sample activities, nothing sent anywhere.
  Saved on the phone; switching disconnects the current connection.
  Laboratory is hidden in release builds unless `--dart-define=LAB=true`.
- flutter_web_auth_2 5.1.0 (latest) still applies the Kotlin Gradle
  Plugin; Flutter warns future versions will refuse it. Watch for an
  update.
- The connect screen's Strava tile is a placeholder: use Strava's official
  brand assets and check their guidelines before release (phase 7).

**Phase 2 status (home/activities):** committed (`phase-2-activities`);
Francisco moved on to phase 3 on 15 Nov 2026 without reporting problems.
- Local database: drift (`lib/data/`), tables `activities` (every source)
  and `preferences` (units, sync state). Start times are wall-clock values
  stored as UTC text (`store_date_time_values_as_text` in build.yaml).
- Strava sync (`lib/features/activities/strava_sync.dart`): first sync
  takes the newest 30; later syncs page down until known activities (max
  5 pages); older pages load on scroll via Strava's `before`. Auto-sync on
  Home if older than 15 min, after connecting, and on pull-to-refresh.
  Sync depth was not answered by Francisco; this was the recommended
  option.
- Disconnect deletes Strava activities from the phone (Strava API terms);
  manual ones stay.
- Manual activities: Add form (`/activity/new`), Edit and Delete from the
  card's ⋮ menu (`/activity/:id/edit`). Types Run, Ride, Hike, Walk,
  Workout.
- Templates carousel tap still says "coming"; the guided flow comes with
  themes in phase 4a. Tapping an activity leads to phase 3 (photo).

**Phase 3 status (photo/crop):** committed (`phase-3-photo`); Francisco
moved on to phase 4a on 15 Nov 2026 without reporting problems.
- Flow: tap an activity → `/create/:activityId/photo` (explainer the first
  time, "Photo access is off" after a denial, else the picker) →
  `/create/:activityId/photo/:photoId` (format and crop, dark theme) →
  `/create/editor` (phase 4a).
- Android can't tell "never asked" from "denied", so the app stores
  `photos.asked` in preferences.
- Photos go through `PhotoLibrary` (`lib/features/photos/`); tests use a
  fake. The crop is non-destructive: `CreationDraft` keeps the photo ID,
  the format (`ShareFormat`: story 9:16, feed 4:5, square 1:1) and the crop
  as fractions of the photo, so export can use the full-resolution
  original. The cropper works on a preview no larger than 2048 px.
- The last format used is offered first (Story the first time).
- iOS photo-permission text is English only for now (needs InfoPlist
  .strings per language later).

**Phase 4a status (editor core):** committed (`phase-4a-editor`);
Francisco moved on to phase 4b on 15 Nov 2026 without reporting problems.
- Themes are data (`lib/features/editor/sticker_theme.dart`): id, name,
  layout (inline, stack, hero, poster, ring, weekday), metric list and
  start position. One renderer (`sticker_view.dart`) draws them all in
  canvas units (1080 wide); `StoryCanvas` places photo, sticker and
  watermark and is used by the editor, theme thumbnails, template
  previews and (phase 5) export.
- `Metric.rate` is pace on foot and speed on rides. A theme is offered
  only if the activity has all its metrics; others are greyed with the
  reason. Strava calories come from the activity detail endpoint, fetched
  when the editor opens.
- Sticker: drag, pinch to resize and rotate (snaps straight within 3°);
  when selected, rotate/remove/resize handles. Removing it leaves the
  photo alone until a theme is picked again. Switching theme puts the
  sticker at the new theme's start position.
- Templates (`storyTemplates`): Story Hero (Big Distance), Top Line
  (Inline Top), Left Stack (Vertical Stack), Race Poster (Poster), all
  9:16. Flow: preview → choose activity (unusable greyed) → photo → crop
  (template format) → editor (template theme). "Race Poster" is a guess
  from the cut-off "Race P…" in the design.
- Last theme and format used are offered first. Share says "coming"
  until phase 5.

**Phase 4b status (sticker controls):** committed (`phase-4b-controls`);
Francisco moved on to phase 5 on 15 Nov 2026 without reporting problems.
- Selected sticker's "A" handle opens Text colour (White, Black, Amber,
  Red, Blue, Green); the contrast handle opens Sticker background, one
  slider from white through transparent (snaps within 0.06) to black.
- `StickerStyle` (colour, background) lives in the draft and is kept when
  the theme changes. Null colour means the theme's own (Poster: amber).
  Poster fills its boxes with the colour and picks black or white text;
  Heart Ring colours the ring and gets a round backing. Text shadow only
  for light text without a backing.
- French "Time" is "Durée", as in the Editor · Français artboard.

**Phase 5 status (share / My Creations):** committed (`phase-5-share`);
Francisco moved on to phase 6 on 15 Nov 2026 without reporting problems.
- Share screen (`/create/share`): its preview is a RepaintBoundary
  exported at 1080 px wide (1080×1920 / ×1350 / ×1080) from a photo copy
  up to 3072 px. "Sticker only" exports the sticker alone on transparency
  with a small run4share mark under it, 1080 wide. PNG throughout.
- Save to Photos uses gal (album "run4share"), then the Saved screen.
  Instagram Stories and More both open the system share sheet (no Meta
  App ID yet). "Remove watermark · PRO" says "coming" until Pro exists.
- Every export is a creation (drift `creations` table, schema 2, PNG in
  the app's documents/creations folder) with its settings as JSON; one
  creation per variant per Share visit, so save + share don't duplicate.
- My Creations: two staggered columns; detail with Share again, Edit
  (reopens the editor if the activity and original photo still exist,
  else says which is missing) and Delete (Photos copies stay).

**Phase 6 status (settings / languages):** committed (`phase-6-settings`).
- Language: Android 13+ opens the system per-app language screen
  (`MainActivity` method channel `run4share/system`, `locales_config.xml`);
  iOS opens the app's Settings page (`CFBundleLocalizations`); Android 12
  and older get an in-app list saved as preference `language`.
- Rate: Settings opens the store listing (in_app_review). The rating sheet
  shows on the Saved screen from the 3rd image saved to Photos, at most
  every 90 days, never after Rate/feedback or a second "Not now".
  "Send feedback instead" opens a new GitHub issue.
- Invite: screen from the design; link is the Play Store URL
  (`lib/app/links.dart`), copy confirms inline, share uses the sheet.
- Privacy policy: draft in `docs/privacy-policy.md` (needs Francisco's
  review, contact details and hosting); Settings links to it on GitHub's
  main branch, so it only resolves once merged to main.
- Translation review: `python3 tool/translations.py export` writes
  `docs/translations-review.csv`; `import` applies reviewers' fixes and
  refuses rows that drop a placeholder.
- Pro and Restore purchase stay "coming" until phase 7.

**Phase 7 status (hardening / release):** committed (`phase-7-release`).
What's left needs Francisco's accounts: see `docs/release-checklist.md`.
- Release signing: upload key `~/.run4share/run4share-upload.jks`,
  `android/key.properties` (gitignored) read by `build.gradle.kts`;
  falls back to the debug key when absent. Signed AAB verified.
- Icon and splash: r4s tile rendered by `tool/icon/render_icons_test.dart`
  into `assets/icon/`, then flutter_launcher_icons / flutter_native_splash
  (config in pubspec.yaml). Adaptive + monochrome icons on Android.
- Strava brand: official, unmodified assets in `assets/strava/` (Connect
  with Strava button, Compatible with Strava, Powered by Strava under
  lists with Strava data). Strava's guidelines make them optional ("if
  you choose to"); used per Francisco's decision.
- Pro: one-off product `run4share_pro` via in_app_purchase
  (`lib/features/pro/`). Entitlement saved as preference `pro.unlocked`;
  Restore asks the store again. Pro removes the watermark (editor,
  share, sticker-only) and unlocks themes with `pro: true` (none of the
  seven launch themes). Without a Play Console product the Pro screen
  says Pro isn't available yet. Laboratory "Pretend Pro" for testing.
- Errors: release builds show a neutral box instead of a broken widget;
  uncaught errors are logged; no reporting service (privacy promise).
- Workout sources show only the phone's own health source: Apple Health
  on iPhone, Health Connect on Android (`lib/app/platform.dart`).
- A test keeps `AppInfo.version` equal to pubspec's version.

**Phase 8a status (Pro sticker pack, part 1):** committed
(`phase-8a-stickers`).
- Editor "Stickers" tool (Pro): extra stickers as canvas layers above the
  theme sticker (`CanvasItem`s in `StoryCanvas`), each movable, sizable,
  rotatable, recolourable and removable; saved in the draft/creation
  JSON (`extras`), exported with the image. Without Pro, tapping one
  opens the Pro screen.
- Kinds (`lib/features/stickers/`): automatic labels (Record, Long run,
  Race day, Sub-X), start time with time-of-day icon, 15 mood phrases (5
  moods x 3) in all languages, 6 stamps/seals (4 round with ring text, 2
  rectangular). All need native review via the translation sheet.
- Schema 3: activities gain `pr_count` (Strava) and `race` (Strava
  workout type 1/11, or the manual form's "This was a race" switch).
- Demo data has "City 10K" (race, PR) to show the labels.
- Sticker-only export still contains only the theme sticker.

Label rules (Francisco, 15 Nov 2026):
- Record: Strava PR (pr_count > 0); otherwise run4share history of the
  same sport: the longest, or the fastest among activities at least as
  long.
- Long run (Longão): a run of 15 km or more.
- Race day: Strava "Race" or the manual switch.
- Sub-X: runs within 4.95-5.4 km, 9.9-10.6 km, 21.0-21.7 km or
  42.1-43.1 km, under the best round mark beaten: 5K 20/25/30, 10K
  40/45/50/60, half 1:30/1:45/2:00, marathon 3/3:30/4.
- Shoe sticker (8b) asks Strava's profile:read_all permission; manual
  activities type a shoe name and km.

**Phase 8b status (Pro data stickers):** committed
(`phase-8b-data-stickers`); Francisco moved on to phase 9.
- New extra-sticker kinds: shoe (name + lifetime distance), route (neon,
  glow, dotted; drawn from the polyline, no map), elevation profile with
  total climb, and splits bars (fastest highlighted, best pace).
- Strava: scope now includes `profile:read_all` (gear); the session
  stores granted scopes. Summary gives `map.summary_polyline` and
  `gear_id`; the editor fetches detail splits (km and mi), the altitude
  stream (downsampled to 120 points) and the gear, each best effort. A
  Strava shoe without the permission shows "Reconnect Strava".
- Schema 4: activities `polyline`, `gear_id`, `splits_json`,
  `elevation_json`; new `gear` table. Manual activities can type a shoe
  (stored as gear `manual:<name>`).
- Demo data has routes, splits, elevation, a shoe and a bike.

**Phase 9 status (Health Connect):** committed (`phase-9-health-connect`).
- `health` plugin 13 (Health Connect now; Apple Health later with the
  same code). Read-only: workouts, distance, calories, heart rate,
  routes, history. `MainActivity` is a `FlutterFragmentActivity`; Health
  Connect's privacy link opens the policy. minSdk 26.
- `lib/features/health/`: `HealthHub` interface (fake in tests),
  `HealthConnectSync` (connect, sync every 15 min / on refresh,
  disconnect revokes and deletes its workouts, revoked access detected).
  First sync reads 365 days with past-data access, else 30; later syncs
  re-read from 2 days before the last sync.
- Workouts are activities with source `healthConnect`, named like Strava
  ("Morning Run"); route, elevation and splits are computed from the
  route's timestamped points, so data stickers work for them too.
- Duplicates (Francisco, 16 Nov 2026): a Health Connect workout is not
  listed when a Strava activity of the same sport starts within 2 min
  and its distance is within 5%; it is not deleted and shows again if
  Strava is disconnected (`hideDuplicates`).

**Phase 10 status (Apple Health + iOS):** code done, runs on the iPhone
16 Pro simulator (no paid Apple Developer membership yet, so no device
build). Not committed yet.
- Same `health` plugin and `HealthConnectSync` (now "the phone's health
  hub"); on iOS workouts are stored as source `appleHealth`. iOS can't
  report a read refusal or revoke access: `hasAccess` is assumed, history
  is always available, disconnect only removes local copies, and an
  empty result shows a hint (Health app › Profile › Apps › run4share).
- iOS project: HealthKit entitlement (`Runner/Runner.entitlements`),
  deployment target 15.0, NSHealthShare/Update texts, and
  `InfoPlist.strings` in en, pt-BR, es, fr, de for photo and health texts
  (closes "English only" from phase 3). Project edited with the
  `xcodeproj` gem, not by hand.
- No "coming soon" actions remain; the helper and string were removed.
- Device signing (Team ID, HealthKit capability on the App ID) waits for
  Francisco's Apple Developer membership.

**Phase 11 status (real activity charts):** committed
(`phase-11-charts`); Francisco approved it on his phone, 16 Nov 2026.
- New Pro extra stickers: heart rate (over time; avg on top, max and
  duration under) and pace (over time, min/km or min/mi, faster drawn
  higher, avg and best). Elevation (over distance) now shows m or ft.
- Data path: `StravaApi.streams` (one request: time, distance,
  altitude, heartrate, velocity_smooth, moving) → `ActivityStreams`
  (`lib/features/stickers/activity_streams.dart`, 200 time slices,
  bucket means) → cached as `activities.streams_json` (schema 5; an
  empty answer is cached so it isn't re-asked; failures retry) →
  `chart_data.dart` (pace = metres per unit / speed; paused slices,
  speeds under 0.5 m/s and spikes beyond 2.5x the median are gaps;
  heart rate outside 30-240 bpm dropped; fewer than 10 readings → chart
  not offered) → `ActivityCharts` built in `StickerFacts` → one line
  painter. `editor_screen.dart` unchanged.
- Holes up to 30 s between real readings are bridged (sparse sources);
  longer ones and pauses stay gaps.
- Health Connect / Apple Health: `hubStreams` builds the same streams
  from heart-rate samples and the timestamped route at sync time.
- Older activities keep their elevation sticker from `elevation_json`;
  `StravaApi.elevation` was replaced by `streams`.
- Editor toolbar (Francisco, 16 Nov 2026): Theme, Stickers and Your
  data (chart icon, Pro). Your data (shoe, route, charts, splits) moved
  out of the Stickers panel into its own tool (`StickersPanel(data:
  true)`); `editor_screen.dart` changed only for that tool.
- Laboratory demo streams (test builds only): a pause in longer runs,
  every 5th activity without heart rate, no GPS streams without a route.

**Phase 12 status (Pro themes):** committed (`phase-12-pro-themes`);
Francisco moved on 16 Nov 2026 without reporting problems.
- Three Pro themes (Francisco chose them from proposals; no design
  artboards): Race Bib (card with pin holes: name, distance as the
  number, time and pace), Receipt (name, date and start time, line
  items, TOTAL = distance, barcode, torn edge) and Scoreboard (dark
  board, digits lit in the text colour, default amber). All need
  distance, time and rate. Bib and Receipt fill with the chosen colour
  and pick black/white text, like Poster.
- New layouts `bib`, `receipt`, `scoreboard` in `sticker_view.dart`;
  `StickerData` gains `name` and `date`. String `receiptTotal`.
- Carousel shows a PRO badge on Pro themes without Pro (shared
  `ProBadge` in `lib/shared/widgets/`); tapping one opens the Pro screen.
  `editor_screen.dart` changed only for that badge.
- Templates for them came in phase 13.
- A test draws every theme for a 4-hour marathon with a long name in
  every language; `tool/preview/theme_preview_test.dart` renders the Pro
  themes to PNGs with the real fonts for a visual check.

**Phase 13 status (Pro templates):** committed
(`phase-13-pro-templates`) 16 Nov 2026.
- Three Popular templates, 9:16, after the four free ones: Race Day
  (Race Bib), Run Receipt (Receipt), Final Score (Scoreboard). A
  template is Pro when its theme is (`StoryTemplate.pro`).
- Without Pro: PRO badge on the Home tile and in the preview title; the
  preview is open to everyone, "Use this template" opens the Pro screen.

**Phase 14 status (onboarding):** committed (`phase-14-onboarding`),
built from `docs/onboarding.md` (the spec, with the decisions it took);
Francisco approved it 16 Nov 2026. His four photos are still to come.
- `lib/features/onboarding/`: four pages at `/welcome` (dark), shown
  only on a true first launch; an update with any activity, creation or
  Strava session marks it done unseen (preference `onboarding.done`).
  Skip / Get started go Home; "See what's in Pro · price" goes Home then
  Pro. Settings › About › Show introduction again replays it (`extra:
  true`) and returns to Settings.
- Art is live `StoryCanvas`es (Big Distance + pace; Inline Top + neon
  route; Vertical Stack full and sticker-only on the shared
  `Checkerboard`; Receipt + Record + heart rate) from
  `onboardingSampleActivity` (10.02 km, demo route/splits/streams via the
  now top-level `demoStreams` and `encodeSplits`). Name is the localised
  sport word.
- Photos: none yet; `assets/onboarding/README.md` says what to add and
  `onboardingPhotos` lists the ones present. Flat colours meanwhile.
- Fix found here: stickers (`StickerView`, `ExtraStickerView`) now ignore
  the phone's font size, so large-font phones no longer get enlarged,
  overflowing sticker text in the editor or the exported PNG.
- `tool/preview/onboarding_preview_test.dart` renders the pages
  (PREVIEW_LANGS, PREVIEW_TEXT_SCALE).

**Phase 15 status (chart extremes):** committed
(`phase-15-chart-extremes`) 16 Nov 2026, before Francisco's phone check
(he asked to move on to Home templates). First idea from
`docs/onboarding.md`'s later list (Francisco didn't pick; Claude took
the first). Home templates followed as phase 16 (`docs/home_templates.md`).
- Heart rate: "Max" at the peak, "Min" at the lowest reading. Pace:
  "Best" at the fastest point, "Slowest" at the slowest. Painted on the
  line with a dot, in bands above and below it; the footer keeps only
  the duration (max/best moved onto the line).
- Fix found here: speed readings while stopped (Strava `moving` false;
  health hubs under 0.5 m/s) are left out before averaging, so slices
  around a pause no longer show a fake slow spike.

**Phase 16 status (Home templates):** code done on
`phase-16-home-templates` from `docs/home_templates.md` (the doc calls it
phase 15; extremes took that number). Committed 16 Nov 2026 after
Francisco ran it on his phone.
- Home: "Make posts like these" + See all, then `FeaturedTemplates`
  (`lib/features/home/featured_templates.dart`): looping `PageView`,
  centre card 9:16 at clamp(width x 0.565, 200, 280), neighbours at 0.82
  scale / 0.85 opacity following the finger, name + "what" line + dots,
  "Use this template". Auto-advance every 5 s; a touch stops it and it
  restarts 10 s later; off with animations disabled, a screen reader,
  Home not on screen or the app in the background.
- See all: `/templates`, `TemplatesScreen`, two-column grid.
- `StoryTemplate` gains sport, extras (`TemplateExtra`), featured,
  `proOnly`, photo (`templatePhotos` lists those present). 11 templates:
  7 featured (Sunrise Half, Summit Day, Mountain Climb, Night Run =
  `final-score` renamed, Race Day, Run Receipt, Coast Walk) + 4 free.
- Decisions (Francisco, 16 Nov 2026, against the doc's table):
  Sunrise Half and Coast Walk are free, as in the artboards; Summit Day
  and Mountain Climb are `proOnly`. Free templates' extras (pace chart,
  route) show in the editor, but Share asks for Pro while any extra
  (or a Pro theme) is on the image (`draftNeedsPro`, dialog in
  `editor_screen.dart`'s Share; the only editor change). Samples: run
  10.02 km (onboarding's), hike 14.6 km 4:32:10 +1,240 m, ride 64.3 km
  2:16:05, walk 8.40 km (1:40:48, Claude's figure; the artboard has no
  time). The route's name in the "what" line is a new string, "Route".
- `lib/features/templates/template_samples.dart` (per-sport samples;
  onboarding uses it), `template_info.dart` (what line, `useTemplate`
  shared by Home and the preview, `templateExtrasFor`, `draftNeedsPro`).
- Using a template: the crop step's Next fetches Strava details first
  (heart rate, pace, elevation come from streams), keeps the extras the
  activity can draw, and shows one "left out" snackbar for the rest.
- Photos: none yet; `assets/templates/README.md` lists what to add.
- Tests: `test/home/template_carousel_test.dart`,
  `test/templates/{templates_screen,template_catalogue,template_extras}_test.dart`,
  Share gate in `editor_test.dart`. Home content now starts below the
  carousel: tests use `tester.showOnHome(...)` / `homeToTop()`.
- `tool/preview/home_preview_test.dart` renders Home and See all.

**Phase 17 status (photo effects + copy sticker):** code done on
`phase-17-effects-clipboard`, the onboarding spec's two remaining ideas
(Francisco, 16 Nov 2026). Committed after it ran on his phone; the
paste into Instagram/TikTok wasn't reported.
- Effects (`PhotoEffect` none / blackWhite / highContrast in the draft
  and its JSON; old creations read as none): colour matrices in
  `lib/features/editor/photo_effect.dart`, applied by `StoryCanvas` to
  the background only, so editor, thumbnails and export match. Editor
  toolbar gains a fourth tool, Photo (`PhotoEffectsPanel`: the photo in
  each effect); the four tools now share the width.
- Pro: anyone can try an effect; Share asks for Pro while one is on
  (`draftNeedsPro`; dialog now "Pro on this image").
- Copy sticker: Share screen, sticker-only mode, a Copy button
  (`ShareActions.copyImage`). Flutter's clipboard is text only, so the
  PNG goes to cache/clipboard/ and the `run4share/system` channel puts
  it on the clipboard: Android via a FileProvider (`${applicationId}.clipboard`,
  cache/clipboard/ only) and `ClipData.newUri`; iOS via
  `UIPasteboard` (AppDelegate now registers the channel). Copying is an
  export, so it's kept in My Creations like Save/Share.
- The Share buttons now share the row width (four didn't fit).

**Phase 18 status (release prep):** committed on
`phase-18-release-prep` (16 Nov 2026); `main` not moved yet.
- `main` fast-forwarded to phase 17 (`e15562c`) on 16 Nov 2026 at
  Francisco's request; CI green. From now on: a branch per phase, then
  fast-forward `main` once Francisco approves on the phone.
- Release AAB builds and is signed with the upload key (fingerprint in
  `docs/release-checklist.md`); Laboratory stays hidden in release
  (`config/strava.json` has no `LAB`).
- `docs/privacy-policy.md` brought up to phase 17 (Apple Health,
  purchases, clipboard copy); `docs/release-checklist.md` updated
  (merge done, photos/translations to supply, Strava's shared per-app
  rate limits, Pro product text, App Store HealthKit review notes);
  `docs/store-listing.md` drafted in all five languages, within the
  stores' length limits.

**Phase 18 status (illustrations):** committed on
`phase-18-release-prep` (16 Nov 2026), from `docs/illustrations.md`.
- 15 original flat illustrations (no people; `tool/art/generate_art.py`)
  turned on: `templatePhotos` lists all 11 templates, `onboardingPhotos`
  all 4 pages. About 0.9 MB in the app.
- Templates gain an optional `position` (Francisco, 16 Nov 2026), used
  on Home, See all, the preview and as the starting position when the
  template is used; themes and the editor default are unchanged.
  Set for Mountain Climb and Top Line (stats at the top), Night Run
  (scoreboard low, on the dark water), Left Stack (over the water) and
  Race Poster (low, clear of the banner); Sunrise Half's pace chart
  moved lower. Checked with `tool/preview/template_sheet_test.dart`.
- Onboarding page 4's heart-rate chart is red (that page only); page 2's
  route is the glow style (neon green vanished on the forest). Page 1's
  picture is precached; Home already precached the first three.
- Pale skies (Francisco asked for a fix, 16 Nov 2026): Story Hero and
  Top Line carry a template `style` with a soft dark backing (0.3, below
  the 0.35 where the text shadow turns off), carried into the editor
  when used. Not done in the generator: `tool/art/generate_art.py` still
  draws runners/cyclists, unlike the shipped no-people JPGs, and no SVG
  renderer is installed; regenerating would need the people removed
  first.
- Test: every listed picture is in the asset bundle.

**Strava live (17 Nov 2026):** real Strava works on Francisco's phone.
Strava API app client ID 188239, callback domain `localhost`; only its
owner can connect until Strava reviews it. Token Worker deployed at
`https://run4share-strava.run4share.workers.dev` (Cloudflare account
Francisco created; workers.dev subdomain `run4share`); client ID and
secret are Worker secrets. Node 22 is in `~/.local/node` (wrangler via
`PATH=~/.local/node/bin:$PATH npx wrangler@4`). `config/strava.json`
has the client ID and Worker URL (gitignored). Francisco pasted the
secret in chat: regenerating it later only means `wrangler secret put
STRAVA_CLIENT_SECRET` again.

**Phase 19 status (form pickers + Strava photos):** committed on
`phase-19-form-strava-photos` (17 Nov 2026); Francisco approved it on his
phone.
- Manual form (Francisco, 17 Nov 2026): the date opens the calendar
  only (no typing switch, no time; the time of day stays: now for a new
  activity, the stored one when editing) and shows "Thu 12 Nov 2026";
  the duration is tap-only and opens hour/minute/second wheels
  (`CupertinoTimerPicker`, exported through `lib/app/material.dart`
  like Material) in a sheet with Done.
- Strava photos: the list's `total_photo_count` is stored (schema 6:
  `photo_count`, `photos_json`). After each sync (and loading older),
  `fetchPhotoLists` asks `/activities/{id}/photos?size=600` for at most
  10 activities that have photos and none cached (or a changed count):
  one request per activity, ever. Cards show all thumbnails in a
  scrolling row (`StravaPhotoStrip`, the card's footer). Tapping one
  fetches it at 2048 px (one more request), saves it in the app's
  documents (`strava_photos/`, not the cache, so Edit again works) as
  photo ID `strava:<unique_id>`, and opens the crop step through a new
  top-level route (`AppRoutes.cropPicked`), so Back goes Home, not to
  the gallery picker. `WithStravaPhotos` wraps the phone's library and
  serves `strava:` IDs from that folder; crop, editor, export and Edit
  again need no change. Disconnecting Strava deletes the folder (API
  terms). Privacy policy draft says so.
- Gotchas: the store looks up the Strava API lazily (building it while
  Settings builds threw); folder deletion is synchronous (async file IO
  never finishes in widget tests).

**Phase 20 status (Health Connect fix, compact Home, portrait):** on
`phase-20-hc-home-portrait`, not committed yet (18 Nov 2026).
- Health Connect never returned workouts on a real phone: the `health`
  plugin reads StepsRecord inside every workout and, without the steps
  read permission, catches the SecurityException and returns an empty
  list for WORKOUT (no error reaches the app). Fixed by requesting
  `HealthDataType.STEPS` (manifest `READ_STEPS`); `hasAccess` now needs
  WORKOUT + STEPS, so a phone that granted the old set is shown as not
  connected and connects again. Steps aren't used or stored; privacy
  policy and the Play declaration note say so. Found by reading the
  plugin's `HealthDataReader.handleWorkoutData`.
- On Francisco's phone, Health Connect still returned no workouts after
  the fix: `adb shell dumpsys healthconnect` showed Google Health
  (`com.fitbit.FitbitMobile`) and Samsung Health with permissions only
  DECLARED (never granted) and "Contributed Data: false": nothing had
  written to Health Connect. Fix is on the phone (Health Connect › App
  permissions › the source app › allow). `dumpsys healthconnect` is the
  quick check for "workouts don't show".
- Empty-list messages no longer name Strava (any source can be the one
  connected).
- Home (Francisco): header pinned above the scrolling list; carousel
  compact (centre card clamp(width x 0.34, 120, 160), dots under it,
  name + what line beside a 40 px "Use this template" button), about
  40 % of the screen.
- Play readiness (Francisco, 18 Nov 2026; personal Play account):
  - Photo picker: first done natively for Android here (phase 20a);
    replaced in phase 20 (Play policy) by image_picker, see below.
  - Privacy policy hosted on GitHub Pages (Francisco must turn Pages on:
    main /docs): `docs/privacy/index.html` built from the Markdown by
    `tool/policy/build_policy.py`, public at
    https://franciscosouza.github.io/run4share/privacy/ (AppLinks,
    MainActivity's Health Connect rationale). Settings opens it in an
    in-app browser tab (`SystemActions.openPage`, url_launcher
    inAppBrowserView). Contact and date still placeholders (Francisco to
    supply).
  - `docs/release-checklist.md` Play section rewritten for a personal
    account (12 testers x 14 days closed test), App content answers,
    Health Connect declaration incl. steps, no photo declaration.
  - Laboratory already hidden in release (`labVisible`).
  - Debug-only log lines in `DeviceHealthHub.workouts` print what Health
    Connect returns; the query reaches one day past now.
- Portrait only: `SystemChrome.setPreferredOrientations` in `main()`,
  Android activity `screenOrientation="portrait"`, iOS Info.plist
  portrait (iPad portrait + upside-down, `UIRequiresFullScreen`).

**Phase 20 status (Play policy):** committed on `phase-20-play-policy`
and merged to `main` (20 Nov 2026), from `docs/play_policy_fixes.md`. Francisco's
Play developer account is created and verified, and the app is created
in Play Console (20 Nov 2026). Publisher contact: Run4Share,
run4share.app@gmail.com (privacy policy and store page); GitHub Pages is
on (`main`, `/docs`). `docs/google-play.md` is Francisco's full Play
guide (it supersedes section 5 of the release checklist).
- Photos come from the system picker on both platforms (`image_picker`:
  Android Photo Picker, iPhone PHPicker; `requestFullMetadata: false`,
  so no iPhone permission). `photo_manager`, the in-app grid, the
  "Photo access" explainer and "access is off" screens, Settings ›
  Photo access and their 16 strings are gone. The photo step opens the
  picker straight away and replaces itself with the crop step
  (`AppRoutes.cropPicked`); backing out pops.
- The pick is copied to `<documents>/photos/<uuid>.jpg` (capped at 4096
  px, JPEG 95: above the 3072 export, and turns HEIC into JPEG; Flutter's
  decoder applies EXIF orientation), ID `photo:<uuid>`
  (`pickedPhotoFile`). Deleting a creation deletes its copy unless
  another creation uses it; `main()` sweeps unused copies at start-up
  (`CreationRepository.forgetUnusedPhotos`).
- Old photo_manager asset IDs (test data only): photo_manager removed
  entirely (Francisco); they read as missing, so Edit again says the
  original photo is gone.
- Manifest: READ_MEDIA_* and READ_EXTERNAL_STORAGE kept out with
  `tools:node="remove"`; WRITE_EXTERNAL_STORAGE max SDK 28 stays (gal).
  iOS: `NSPhotoLibraryUsageDescription` removed (Info.plist and the five
  InfoPlist.strings); `NSPhotoLibraryAddUsageDescription` stays.
- Support page: `docs/support/index.html`, public at
  https://franciscosouza.github.io/run4share/support/ (commit `23ea960`).
- Store listing in `store/google-play/` (fastlane layout). Phone
  screenshots: 8 real Galaxy S22 captures (`captures/en-US/N.jpg`)
  framed and captioned in five languages by
  `tool/store/make_play_screenshots.py`; `make_play_assets.py` now only
  makes the icon and feature graphics. `store/strava-review/` holds the
  screenshots sent with Strava's app review.
- Closed test: 12 testers opted in on 26 Nov 2026 (Francisco); the
  14 days end about 10 Dec 2026, then apply for production access
  (`docs/google-play.md`).
- `docs/ai_studio.md` + `design/AI Studio · *.png`: approved design for
  an on-device AI Studio (Pro), not started; its "Phase 19" label is
  stale (19 was taken).
- `compileSdk = 36`, `targetSdk = 36` explicitly. Release bundle checked:
  targetSdkVersion 36, versionCode 1 / versionName 1.0.0, no READ_MEDIA_*
  and no AD_ID.

**App Store prep (28 Nov 2026):** on `support-page`, from
`docs/app-store.md` (Francisco's full App Store guide; supersedes the
checklist's iOS section). Francisco has the Apple Developer account and
an iPhone for TestFlight.
- iPhone only (Francisco): `TARGETED_DEVICE_FAMILY = 1`, iPad
  orientations removed. `ITSAppUsesNonExemptEncryption` false.
  `ios/Runner/PrivacyInfo.xcprivacy` (no tracking, nothing collected,
  file timestamps C617.1, UserDefaults CA92.1), added with the xcodeproj
  gem.
- Signing: paid team `6QKWH2VWD6` (individual, Francisco), automatic
  signing; `flutter build ipa` signs for the App Store (29 Nov 2026).
- Store links by platform: `AppLinks.storePage` (Play on Android, App
  Store on iPhone); `AppLinks.appStoreId` is 6840551673 (App Store
  Connect app created 29 Nov 2026, SKU run4share-ios). Rate subtitle split into `settingsRateSubtitleApple` /
  `Play` (no "Google Play" on iPhone).
- Onboarding sets light status-bar icons (were dark on dark on iPhone).
- `store/app-store/metadata/<locale>/` (fastlane deliver layout):
  name, subtitle, promotional text, keywords, description (Apple Health
  instead of Health Connect), support and privacy URLs.
  `make_play_screenshots.py --apple` frames iPhone captures
  (`store/app-store/captures/en-US/N.png`) at 1320 x 2868; captures not
  taken yet (Francisco, from the TestFlight build).
- Runs on Francisco's iPhone 16 Pro Max (with HealthKit); not uploaded yet.
- Save crashed on iPhone (found 29 Nov 2026 on the phone): gal's album
  needs full library access (`NSPhotoLibraryUsageDescription`, removed in
  phase 20). Francisco chose no album on iPhone: add-only permission,
  images land in Recents; Android keeps the "run4share" album
  (`DeviceShareActions.useAlbum`). The App Store upload check (90683)
  still demands `NSPhotoLibraryUsageDescription` because gal references
  the API, so it's back in Info.plist and the five InfoPlist.strings,
  saying the library is never read; the app never requests it. Crash logs: `xcrun devicectl device
  info files --domain-type systemCrashLogs`.

**App Store submission (29 Nov 2026):** iOS App 1.0, build 1.0.0 (1), and
`run4share_pro` submitted together for review (manual release). App
Store Connect app ID 6840551673, primary language English (U.K.) using
the `en-US` metadata; China mainland excluded (its Security Assessment
and AI-content filings); Francisco declared as DSA trader; MRDP "no
personal services"; not a regulated medical device. Pro base price
United Kingdom (GBP). Screenshots: `store/app-store/screenshots/6.3/`
(the slot App Store Connect asks for) and `6.9/`. Keywords carry no
brand names (guideline 2.3.7). External TestFlight testers being added.
Next: Apple's verdict, then Francisco clicks Release; any later build
needs the build number raised.
Rejected 29 Nov 2026 under 2.1 (Information Needed: screen recording,
purpose, setup, services, regions, regulation); answered with
`docs/app-review-notes.md` (notes + attached recording) and resubmitted
the same build with `run4share_pro` the same day (9:03 PM).

**v2 plan (29 Nov 2026):** `docs/v2_plan.md`, phases 21–28 for 2.0.0;
Francisco answered its 11 questions (all as recommended), recorded there.

**Phase 21 status (quick wins):** committed on `phase-21-quick-wins`;
Francisco approved it on his iPhone and Galaxy (29 Nov 2026).
- Scroll to top: `lib/app/tab_scroll.dart` (one ScrollController per
  tab, `tabScrollProvider`). Tapping the open tab scrolls it up (from far
  down it jumps to two screens first). `AppShell` puts the open tab's
  controller as the Scaffold's PrimaryScrollController, so the iPhone
  status-bar tap does it too; the body sits under
  `PrimaryScrollController.none`.
- Editor opens on the toolbar (`_panel` starts null); the crop step
  already places the theme.
- Home carousel: no "Use this template" button (tap the centre card →
  preview). Smoother: cards in a RepaintBoundary, neighbours faded by a
  scrim instead of `Opacity`, photos decoded at card size
  (`TemplateCanvas.decodeWidth`, precache uses the same `ResizeImage`),
  and a page change rebuilds only the dots and text (`_shown`
  ValueNotifier), not the cards mid-swipe.

**Phase 22 status (analytics):** code done on `phase-22-analytics`, not
committed (29 Nov 2026). Firebase project `run4share-e30dc` (account run4share.app@gmail.com)
connected with flutterfire 1.5 on 29 Nov 2026 (`docs/firebase.md`);
built and installed on both phones; Francisco saw the events in
DebugView from the Galaxy (29 Nov 2026).
- `lib/features/analytics/`: `Analytics` interface (`NoAnalytics`,
  `FirebaseAnalyticsService`), `AnalyticsEvent` enum (snake_case ids),
  `ref.track(...)` on Ref and WidgetRef, consent preference
  `analytics.consent` (null = not asked), `AnalyticsAskCard` at the top
  of Home until answered, Settings switch "Help improve run4share",
  user properties (`is_pro`, `sources`, `units`, `app_language`).
- Screen views: router delegate listener, `screenName(path)` without IDs;
  pushed routes report their own path (`ImperativeRouteMatch`).
- Crashlytics: `errorReporter` in `error_view.dart` (FlutterError and
  PlatformDispatcher errors), only after consent, never in debug.
- Off by default natively (Info.plist / manifest meta-data); no IDFV, no
  ad personalisation; `AD_ID` and ad-services permissions removed;
  checked: no AdSupport in the iOS binary, no AD_ID in the APK.
- Tests: `FakeAnalytics` (in `baseOverrides`, consent false so no card)
  throws on any event parameter outside its allow-list: the guard that
  workout values never reach analytics.
- Privacy policy updated (section "Usage and crash reports") and its
  page rebuilt; it goes public when this reaches `main`, so merge to
  `main` only with the v2 release. App Privacy / Data safety answers are
  in `docs/firebase.md` (phase 28).
- firebase-tools 14 installed under `~/.local/node` (the
  `/usr/local/bin/firebase` binary is Intel and doesn't run).

**Phase 23 status (free tier + NEW):** code done on
`phase-23-free-tier`; Francisco approved it on the Galaxy (29 Nov 2026).
- Free without Pro (`lib/features/pro/free_items.dart`): the automatic
  labels, the neon route, Black & White. `draftNeedsPro` and the
  editor's add-sticker gate read it. The toolbar's Stickers, Your data
  and Photo tools lost their PRO marks (each holds free items); PRO now
  sits on each locked tile (phrases: on the section title).
- NEW (`lib/features/news/new_items.dart`): `newItemVersions` maps item
  IDs (`theme:`, `template:`, `effect:`, `sticker:<kind>[.<value>]`) to
  the version that added them; empty until phase 24 adds items. NEW
  until used once or 30 days after the first run with that version
  (preference `new.items`, JSON: since + used). Fresh installs count
  too. `ItemBadge` shows NEW, else PRO, else nothing; toolbar tools show
  NEW when they hold a new item. Events `new_badge_seen` (once per item
  per launch) and `new_item_used`, parameter `item_id`.

**Phase 24 status (new stickers):** code done on `phase-24-stickers`,
Francisco approved it on the Galaxy (29 Nov 2026).
- Themes: Pills (free; layout `pills`: date, sport icon, then each
  figure in an outlined capsule, wrapping), Logbook (Pro; name, sport ·
  day, rows with dotted leaders) and Day Ticket (Pro; outlined tag with
  a punched hole and torn edge: sport icon, weekday, day; needs no
  metric, so any activity). `StickerTheme.optional`: metrics shown when
  present, never required.
- New metrics: `elevation` (m/ft) and `effort` (Strava's Relative
  Effort, `suffer_score`; schema 7 `activities.suffer_score`, from the
  list and the detail, kept when a later list lacks it). Health and
  manual activities have no effort.
- Split bars (Pro): Your data, `ExtraKind.splits` with value `bars`
  (`splitBars`); one horizontal bar per km/mi, time at the right, a
  short last split labelled with its distance ("0.05"). NEW IDs:
  `sticker:splits.bars`; the three themes are `theme:<id>`.
- `sportIcon(SportKind)` is now top-level in `activity_format.dart`.
- `tool/preview/theme_preview_test.dart` renders Pills too and loads
  the Lucide font.

**Phase 25 status (calories as food):** code done on
`phase-25-calories-food`; Francisco approved it on his phone (29 Nov
2026).
- `ExtraKind.food`, value = the food (`lib/features/stickers/food.dart`):
  banana 105, burger 500 (both free), milkshake 350 (Lucide `milk`, the
  closest icon), can of soda 140, latte 190, cupcake 300, slice of
  pizza 285, doughnut 250 kcal. Needs calories.
- "≈ 1½ burgers" over "743 kcal burned": halves, never under ½ ("half a
  banana"), whole from 10. ARB plurals `food<Name>(count, amount)`:
  count 0 = half, 1 = one, 2 = more; `amount` is the text ("1½").
- Your data panel: a "Calories as food" row: Surprise me (roundest
  amount of at least one, among the foods the user may use), then each
  food as an icon tile; PRO on the six Pro foods. One NEW tag,
  `sticker:food`.
- `tool/preview/food_preview_test.dart` (PREVIEW_LANG) renders all
  foods; `loadPreviewFonts` is shared from the theme preview.

**Phase 26 status (photo styles):** code done on
`phase-26-photo-styles`; Francisco approved it on his phone (29 Nov
2026).
- `PhotoEffect.film` (saturation 0.8, blacks lifted, highlights eased,
  warm cast) and `PhotoEffect.duotone` (brightness mapped from navy
  #0A1B38 to light brand blue #C4E4F7), both colour matrices in
  `photo_effect.dart`, so editor, thumbnails and export match. Pro;
  NEW tags `effect:film`, `effect:duotone`. Strings in five languages.
- `tool/preview/effects_preview_test.dart` renders a picture in every
  effect (PREVIEW_PHOTO for your own JPG).

**Phase 27 status (story hashtag):** code done on
`phase-27-story-tags`; Francisco approved it on his phone (29 Nov
2026). Simplified by
Francisco: no Meta integration, no App ID, nothing drawn on the image.
- Share › Instagram Stories copies `#run4share` (`storyHashtag`) to the
  clipboard (`ShareActions.copyText`), shows "#run4share copied: paste
  it into your story", then opens the system share sheet as before.
  More is unchanged.

**Analytics consent asked after the first save (Francisco, 29 Nov
2026):** the Home card is gone. The Saved screen shows a "Help improve
run4share?" sheet once (`analytics_ask_sheet.dart`, preference
`analytics.asked`) when consent was never answered; swiping it away
leaves collection off. The rating sheet waits for a later visit. The
Settings switch still works any time. Privacy policy and
`docs/firebase.md` say so. Committed on `phase-27-story-tags`.

**Home header without Connect Strava (Francisco, 29 Nov 2026):** the
header's "Connect Strava" pill and its string are gone; Strava is
connected from Home's "Bring in your workouts" list or Settings. Tests
use `tester.connectStravaFromHome()` / `stravaConnectOnHome`.
Committed on `phase-27-story-tags`.

**Template pictures, workout templates, sport filter (4 Dec 2026):**
code done on `template-pictures` (from `phase-27-story-tags`), from user
feedback: people expected to post the template's own picture, and
workouts without distance had no template. Mockups Francisco approved:
https://claude.ai/artifact/PuoCZjJMdE22p9dZHuxJ7r. Not committed yet.
- Preview: a row of the template's pictures (`StoryTemplate.pictures`:
  its own, then `morePictures` from the set). "Use this template" asks
  (sheet, Francisco's idea): "Use the template's picture" → choose
  activity (Step 1 of 2) → editor directly, no gallery or crop; or
  "Choose from my photos" → the old gallery + crop flow.
- A template picture is photo ID `template:<name>`, served from the
  asset bundle by `WithTemplatePictures` (`lib/features/photos/
  template_pictures.dart`), crop 0,0,1,1; editor, export, My Creations
  and Edit again need nothing else. Choice in `templatePictureProvider`.
  `startDraft` (`lib/features/templates/template_start.dart`) is shared
  by the crop step and this path.
- Editor › Photo: "Choose from my photos" swaps the photo, keeping
  stickers and format (crop step in replace mode, route
  `AppRoutes.cropReplace`, no format choice).
- New free theme Big Time (hero layout, duration). Day Ticket shows the
  duration after the date when known.
- Templates Gym Hour (free; Big Time + burger food sticker) and Studio
  Flow (Pro; Day Ticket + heart-rate chart), sport workout, in the
  carousel 2nd and 5th; NEW tags. Two new illustrations (gym at dawn,
  studio) in `tool/art/generate_art.py`; sample workout 52:14, 743 kcal.
- Sport filter (`lib/shared/widgets/sport_filter.dart`): All + sports
  present with counts, hidden with one sport; on Home's activity list
  and on See all (Francisco asked for both). "Other" counts as Workout.
  Event `sport_filter` (sport, from); `template_use` gains `which`
  (template/own); `photo_replaced`.
- Fix found here: `StoryCanvas` no longer calls setState after a theme
  thumbnail scrolled out of the carousel.
- 24 more templates (Francisco approved the canvas, 4 Dec 2026), See
  all only: ride 7 (Solo Sunrise, Pain Cave, Home Spin, Café Stop,
  Singletrack, Speed Lane, Finish Line), hike 8 (Autumn Trail, Snowy
  Pass, Coastal Cliffs, Jungle Trek, Desert Canyon, Base Camp, Trail
  Race, Spring Lake), walk 4 (Garden Stroll, City Walk, Treadmill Walk,
  Sunset Beach), workout 5 (WOD, Kettlebell, Station Race = HYROX-style,
  no brand name; Iron Gym, Cardio Room). 37 templates; new pictures in
  `tool/art/generate_art.py`, rendered with headless Chrome. NEW tags.
- Three free templates per sport, the rest Pro (Francisco): Race Poster
  became Pro. A test checks the free set per sport.
- See all: the sport filter has no counts (`SportFilter.showCounts`);
  a new Pro tile shows NEW and PRO side by side (`ItemBadge.both`). PRO
  still shows only without Pro.
- Route on a background (Francisco): on a card's photo row, the route
  comes first at the same size (`RouteThumbnail`); any activity with a
  route gets the row, photos or not, any source (`hasPhotoRow`). Tapping it opens
  `/create/:activityId/route` (`RouteBackgroundScreen`, dark): eight
  gradients (`lib/features/photos/backgrounds.dart`, photo ID
  `background:<name>`, drawn as a 1080x1920 PNG by `WithBackgrounds`)
  then the template pictures of the activity's sport. Next opens the
  editor, 9:16, with the free neon route in the middle (`startDraft`
  gained `extras`). Event `route_open`; `photo_picked` from
  `route_background` / `route_picture`. No map tiles (no provider).

**Release 1.0.1 (3) (4 Dec 2026):** Francisco wanted the approved,
unreleased 1.0.0 (1) replaced by everything since (phases 21–27 and the
template work). App Store Connect showed no Cancel / Developer Reject for
*Pending Developer Release*, and a build's version must match the store
version, so: release 1.0 (1), then submit **1.0.1 (3)** as an update.
1.0.0 (2) was uploaded too and only serves TestFlight. `main` pushed
(privacy policy with analytics public). Steps: `docs/release-1.0.1.md`;
What's New in `store/app-store/metadata/<locale>/release_notes.txt`.
- Done by Francisco, 4 Dec 2026: App Privacy and Data safety updated;
  1.0 (1) released; 1.0.1 (3) submitted to App Review; 1.0.1 (3) on
  the Play closed track (Closed testing - Alpha) sent for review.
  Next: Apple's verdict, then Release This Version; Play production
  access after the 14 days (about 7 Dec).
- Uploads from this Mac work once Xcode is signed in: archive with
  `flutter build ipa`, then `xcodebuild -exportArchive` with
  `destination` `upload` and `-allowProvisioningUpdates` (outside the
  sandbox).
- Crashlytics symbol upload failed in `flutter build ipa` (its script
  lives in `build/ios/SourcePackages`, not the archive's BUILD_DIR); the
  Run Script phase now looks there too.
- The AAB build prints "failed to strip debug symbols"; the bundle is
  produced, signed with the upload key, and its .so files are stripped
  sizes (libflutter ~11 MB).

**Phase 29 status (your own video), trial only:** on `phase-29-video`,
not committed (8 Dec 2026), from `docs/depth_video_plan.md`; Francisco
approved the design canvas
(https://claude.ai/artifact/PxNLnHbAmVgbz6cL2SK89W). The phase's screens
are not started: they wait for the trial's result on both phones.
- `VideoExporter` (`lib/features/video/`, channel `run4share/video`):
  trims, crops, lays one transparent PNG (drawn by `StoryCanvas`) over a
  clip; H.264 MP4, 30 fps, SDR. iPhone: AVFoundation
  (`VideoExporter.swift`, `VideoChannel.swift`); Android: Media3 1.11.1
  (`VideoExporter.kt`).
- Settings › Laboratory › Video trial (`video_trial_screen.dart`, English
  only, not in store builds): picks a clip, exports its first 15 s, shows
  the time taken, saves or shares it.
- `tool/video/check_export.sh <folder>` runs the iPhone exporter on
  made-up clips on the Mac; `tool/video/device_check.dart` runs the app's
  exporter on them in a simulator or emulator.
- Checked: all six clips (rotated, landscape, 4K 60, HDR, silent) in the
  iPhone simulator. Android emulator: all but HDR, which fails there
  (cause not known; try on the Galaxy). The emulator's H.264 decoder also
  loses B-frames, so its frame counts are not a guide.

**Phase 29, video templates (8 Dec 2026):** code done on
`phase-29-video`, not committed; installed on Francisco's iPhone, not
confirmed yet.
- Seven scenes drawn by Flutter (`lib/features/video/scenes.dart`, 360x640
  design units) with the user's figures inside them; no video files ship.
  `paintVideoTemplate` draws previews and the export: 6 s, 1080x1920,
  30 fps, no sound, raw frames to the native `FrameWriter` (Swift and
  Kotlin, channel `run4share/video`).
- Free: only Above the Clouds and Lift Off (Francisco, 8 Dec 2026); every
  other video is Pro. NEW tags `video:<id>` at version 2.1.0.
- Templates screen: Videos | Photos, opening on Videos. Flow: preview → activity → editor →
  share (`/video/:id`, `/activity`; see the editor section below). Messages show in the
  line above the buttons, not a snackbar. Kept in My Creations.
- Home carousel mixes both (`featuredCards`, 15 cards, Above the Clouds
  first); only the centred video plays; a video stays 7 s, a photo 5 s.
- Sport filter shows names only, no counts, on Home too (Francisco).
- Tests: scenes stand still (`scenesMoveProvider`); with them moving,
  `pumpAndSettle` runs until the carousel reaches a photo.
- iPhone files are stored darker than Android's on purpose: Apple's
  encoder converts sRGB to its Rec. 709 curve and its players undo it.
- `tool/video/device_check.dart` makes all seven on a device;
  `tool/preview/video_preview_test.dart` renders the scenes.

**Phase 29, your own video (8 Dec 2026):** code done on `phase-29-video`,
not committed; walked through in the iPhone simulator, not confirmed on a
phone yet.
- Flow (`lib/features/video/own_video_*`): activity → system picker →
  Choose the moment (trim to 15 s, crop, 9:16 / 4:5 / 1:1, sound) → Your
  stats → export, save, share. State in `ownVideoProvider`. Starts from
  the card on top of Templates › Videos, or by picking a video after
  tapping an activity on Home (photo templates still offer photos only).
- Whole-workout figures (next section), each its own sticker. Figures and the
  neon route are free; Splits and the HR chart are Pro, as on photos.
- My Creations: no schema change; a video is an `.mp4` with a `.jpg` still
  beside it (`CreationKind.isVideo`). Share again and Delete, no Edit.
- `forgetPickedClips` (start-up) deletes clips left by the picker; the
  privacy policy says so.
- Android gotchas: `useAndroidPhotoPicker()` in `main()` (else Android 15
  and older open the file browser); the overlay PNG is decoded with
  `inPremultiplied = false` because Media3 multiplies by alpha itself.
- `AppButton` shrinks a label that doesn't fit; `AppShell` sets dark
  status-bar icons (coming back from a dark screen left them white).
- Home carousel: `featuredVideos` places the videos, never two in a row.
- Still to do: Edit again for videos, HDR clips on the Galaxy.

**No live stats (Francisco, 8 Dec 2026):** live figures and Match your clip
were built and then removed: own videos always show the whole workout. The
clip's filming time is no longer read. Don't bring them back unasked.
- Your stats offers everything the activity has: distance, time, pace or
  speed, average HR, climb, calories, Effort, max HR and best pace (top
  speed on rides), the last two from the recording (`videoStickerData`);
  route; splits, HR, pace and elevation charts and shoe (Pro). The first
  five offered at the start are unchanged.
- `VideoJob.overlays` still takes several PNGs: Count up needs them.

**Phase 30a, Motion (8 Dec 2026):** code done on `phase-29-video`, not
committed; Francisco approved it on his iPhone, except the wording of
"Behind the clouds" (now "Behind bright areas", with a how-to line when
it's on). This is own videos; photos and templates: next section.
- Your stats › Motion (`motion_panel.dart`): Count up, Fade in, Still (the
  default), when the stats appear (whole seconds), Behind bright areas. Pro
  (plan's Q2), tried by everyone; Share asks, or offers "Without motion".
- `video_motion.dart` is the timing for preview and export. Count up runs
  the first of distance, time, climb, heart rate, then the others appear:
  one PNG per frame for 2 s (`overlayMoments`). Fading is done by the native exporters.
- Behind bright areas (`clouds` in code): bright, pale pixels drawn again
  over the stickers. The weights and limits are in three places and must
  stay equal: `video_motion.dart` (preview), `VideoExporter.swift`,
  `Stickers.kt`. To be tuned on real sky clips.
- Checked: `tool/video/check_export.sh` (iPhone exporter on the Mac) and
  tests. The Android side only compiles.

**Template videos in the editor, photos that move (8 Dec 2026):** code
done on `phase-29-video`, not committed; Francisco approved it on his
iPhone. Francisco asked for themes, stickers, data and effects
on template videos, as on photos.
- Flow: preview → activity → editor → Share. The draft's photo ID is
  `video:<template ID>` (`scenePrefix`); `WithScenes` serves a still of the
  scene for thumbnails and Edit again, the editor draws it moving.
- The scene's own figures or a theme, not both: Theme's first tile is "In
  the scene" (`CreationDraft.sceneFigures`). Off, `SceneCanvas.text` draws
  nothing; a plate behind figures needs `if (c.figures)`.
- Editor › Motion (fifth tool): Count up, Fade in, Still, and when. A photo
  with motion is shared as a 6 s MP4 in its own format. Pro, tried by
  everyone (`draftNeedsPro`).
- `LoopClock` (one 6 s clock), `moving_canvas.dart` (`stickersAt`,
  `DraftBackground`, `LookBuilder`), `VideoShareScreen` (`/create/video`,
  reads the draft), `renderVideo`.
- These videos keep their draft in My Creations, so Edit works; own clips
  and template videos made before this have no Edit.
- `PREVIEW_FIGURES=0` on `tool/preview/video_preview_test.dart` renders the
  scenes without figures.

**Phase 31, Surface (8 Dec 2026):** code done on `phase-29-video`, not
committed; Francisco approved it on his iPhone.
- The contrast handle, now on every sticker (photos, template videos, own
  clips), opens Surface (`SurfacePanel`): Sticker / Painted / Light, Tilt
  (±20°) and Turn (±30°). The theme sticker keeps its background slider
  there, under Sticker only.
- `StickerSurface` (look, tilt, turn) is part of `StickerPlacement` and its
  JSON; older creations read as flat. It survives a theme or format change.
- `lib/features/editor/surface.dart`: paint is black (Painted, 0.78) or
  white (Light, 0.76) laid see-through, which equals multiply / screen with
  a grey. So no native blending: every export matches the editor. The
  design's brown ink would need real blending on each phone.
- Painted stickers are drawn in white, then their light parts become paint:
  shadows vanish, dark text on a fill (Poster, Bib) is left bare like a
  stencil. No text colour while painted. Sticker-only export stays plain.
- Pro, tried by everyone: Share asks (`draftNeedsPro`), own clips offer
  "Plain stickers". The background slider stays free. NEW `tool:surface`.
- `tool/preview/surface_preview_test.dart` renders it on bricks and asphalt.

**Phase 32, Depth (8 Dec 2026):** code done on `phase-29-video`, not
committed; Francisco approved the cut-outs on his iPhone. Android only
compiles.
- Editor › Depth, only on the user's own pictures (`photo:`, `strava:`;
  `CreationDraft.canHaveDepth`): Flat, Behind you, Weave, Colour pop; a
  Layer handle per sticker (In front, Through, Behind); Touch up
  (`/create/editor/touch-up`). Behind you is free; mixed layers, Through
  and Colour pop are Pro (`depthNeedsPro`), tried by everyone. NEW
  `tool:depth`.
- `lib/features/depth/`. `SubjectSegmenter`, channel `run4share/subject`:
  raw pixels of the crop (1080 wide) in, one opacity byte per pixel out,
  null when nothing is found. iPhone: `SubjectFinder.swift` (Vision; iOS
  17+ any subject, 15–16 people only). Android: `SubjectFinder.kt` (ML Kit,
  model from Play services).
- `Masked` cuts the person's shape out of the sticker; the person is never
  drawn again on top. So stickers keep their order and Motion's picture of
  the stickers alone works. Colour pop is the only second drawing.
- Through: a route's lower half is in front, other stickers' left half.
  Weave uses it for the route, or the theme sticker without a route.
- Each sticker's layer is in `StickerPlacement`; `DepthSettings` holds the
  mode (new stickers follow it), Colour pop and the brush strokes. The
  cut-out is never saved: `subjectProvider` finds it again.
- ML Kit sends Google diagnostics without asking (never the picture): in
  the privacy policy, and Data safety must change with the first Android
  release that has Depth (`docs/firebase.md`).
- `tool/depth/check_subject.sh <folder> <photos>` runs the iPhone's finder
  on this Mac; `tool/preview/depth_preview_test.dart` renders the screens.

**Next release plan (Francisco, 10 Dec 2026):** five phases, each
confirmed on the phone: 33 privacy and fixes, 34 new templates, 35 map
video, 36 reminders, 37 welcome. Designs approved on
https://claude.ai/artifact/JooFRQAE8ghcjSsWovkgMf except the music player
(Now Playing, Mixtape: redrawn like an iPod classic, waiting for a yes).
- New templates: 7 videos and 8 pictures (pets, gear), drafts in
  `tool/video/drafts/`. Free: Fetch and Good Dog. No Pets/Gear filter,
  sports only.
- Map video: route only first, real streets in a later update. Free: side
  map on a colour with the watermark; photos, pictures and Big map are Pro.
  Its numbers may move.
- Reminder when a workout is ready: permission asked after the first post;
  Apple Health and Health Connect first, Strava later.
- New welcome for new users only; everyone else gets a "What's new" card
  once.
- Saving unfinished edits ("Carry on where you left off"): not now,
  Francisco will do it later. Don't build it unasked.

**Phase 33 status (privacy and fixes):** code done on
`phase-33-privacy-fixes`, not committed; Francisco approved it on their
iPhone (10 Dec 2026).
- Route privacy (`lib/features/privacy/`): Settings › Privacy cuts the first
  and last part of the route off everything shared. Off by default; a sheet
  asks the first time a route is used (route background, route sticker, or
  Share with a route on it; after "Hide", Share stops once so the change is
  seen). Preference `route.privacy`.
- `visibleRoute` cuts along the line, in proportion to it (`RouteCut`: Small
  3 %, Medium 6 %, Large 10 % per end, at least 100 m; one end up to 1.3x,
  so home isn't in the middle of a loop's gap). Francisco, 11 Dec 2026:
  the first version's fixed circles ate small maps and whole out-and-back
  routes; don't bring them back. Passing home again midway still shows, and
  Settings says so. No start or finish marks while hidden. Home's small
  route stays whole (only the user sees it).
- `StickerFacts.hasRoute` is the check for "can show a route", not
  `activity.polyline != null`.
- Editor: Undo and Redo took the title's place. History lives in
  `CreationDraftNotifier` (50 steps; one drag or slider move is one step,
  through `_edit`'s group). The theme the app picks itself isn't a step.
- Settings › Help › Contact us and "Send feedback instead" open an email
  to run4share.app@gmail.com; without a mail app the address is copied.
- Pro screen: three Pro videos playing and seven benefits (phase 35 added
  map videos).
- `tool/preview/privacy_preview_test.dart` renders these screens.

**Phase 34 status (pet and gear templates):** code done, on
`phase-33-privacy-fixes` too, not committed; Francisco approved it on their
iPhone (11 Dec 2026).
- Videos: Fetch (free), On Top, King of the Savannah, Loud, Cap On, Gel
  Boost (Pro); scenes in `scenes_pets.dart` and `scenes_gear.dart`. Without
  the scene's figures the cat sits on a shelf and the gel fills a glass.
- Pictures: Good Dog (free), Cat Nap, Hidden Lion, Muddy Paws, Race Kit,
  Gel Wall, Heavy Metal (Pro); drawn by `tool/art/pictures.dart`,
  `make_pictures_test.dart` writes them.
- Fetch and Good Dog are in Home's carousel. NEW tags `2.2.0`: a new string,
  because 2.1.0's tags shipped in 2.0.0 (4).
- Now Playing and Mixtape wait in `tool/video/drafts/` and
  `tool/art/pictures.dart` for Francisco's yes on the player.
- `PREVIEW_ONLY=id,id` on the video and template sheet previews.

**Phase 35 status (map video):** code done, on `phase-33-privacy-fixes`
too, not committed; Francisco approved it on their iPhone (11 Dec 2026).
- The route draws itself while the figures count and the splits grow:
  `lib/features/map_video/`. Side map or Big map, 6 / 10 / 15 s, 9:16, no
  sound. Route only: real streets wait for a later update.
- Free: side map on one of five colours, with the watermark. Photos,
  pictures and Big map are Pro, tried by everyone; Share offers "Use the
  free style".
- Starts from the route on an activity's card, or "Make a map video" on top
  of Templates › Videos. Both open `RouteBackgroundScreen`, which now has
  Video | Photo: Photo is the old way (neon route in the editor) and can
  take the user's own photo too.
- `MapWorkout` gives the figures at any part of the way, from the recorded
  streams; without them they rise evenly. The last moment has the workout's
  totals. `MapScene` draws previews and the file alike.
- Hidden ends: hidden points are dropped before anything is framed or
  drawn, with no start mark. "Hide start and end" is the Settings switch.
- My Creations: settings JSON with `mapVideo: true` (`mapVideoOf`), so Edit
  reopens the setup screen. NEW `video:map`.
- `tool/preview/map_preview_test.dart` renders the looks,
  `map_screens_preview_test.dart` the screens; `tool/video/device_check.dart`
  with `MAP_ONLY=true` makes two real files.
- Uncommitted work by phase, as git trees for separate commits: 33
  `1a7ee586`, 33 + 34 `d3294721`, 33 + 34 + 35 `5b25adda`, all four
  with 36 `1aafab1c`.

**Phase 36 status (reminders):** code done, on `phase-33-privacy-fixes`
too, not committed; Francisco approved it on their iPhone (11 Dec 2026).
- "Your 10.02 km morning run is ready to share.": one notification per new
  Apple Health / Health Connect workout, made on the phone, no server, no
  plugin. `lib/features/reminders/`, channel `run4share/reminder`
  (`WorkoutReminder.swift`, `WorkoutReminder.kt`). Strava later.
- Off by default. Asked once on the Saved screen, only with a health source
  connected; then the analytics question waits for a later save. Switch:
  Settings › Preferences › Workout reminders (connects the source first).
- The sentences (5 sports x 5 parts of the day, with and without distance)
  are written by Dart in the app's language and kept by the phone's side.
  Only workouts finished after turning it on, at most a day old, not already
  synced (`seen`), and never while the app is on screen.
- A tap does what tapping the workout's card does: syncs if needed, then the
  photo picker.
- iPhone: `HKObserverQuery` + background delivery (entitlement). iOS 27 wakes
  the app only with Background App Refresh on; when it's off the app says so.
  Simulators never wake the app ("unsupported platform"), so only a real
  phone can prove that part.
- Android: a WorkManager job every 15 minutes at the soonest; needs
  `READ_HEALTH_DATA_IN_BACKGROUND` and `POST_NOTIFICATIONS`, asked after the
  yes. Add the first to Play's Health Connect declaration before release
  (`docs/google-play.md`).
- `tool/reminders/device_check.dart` saves a run to try it in a simulator.

**Phase 37 status (welcome, What's new, Saved for videos):** code done, on
`phase-33-privacy-fixes` too, not committed; Francisco approved it on their
iPhone (11 Dec 2026).
- Welcome: five pages for new users (`lib/features/onboarding/`), art drawn
  live from the app's videos, only the page on show moves. `depth_scene.dart`
  is page 4's bike, not a template. The old photos (`assets/onboarding/`)
  are gone. French welcome now says "vous", like most of the app.
- A fresh install is one without `onboarding.done`, activities or creations.
  The Strava login doesn't count (fixed 11 Dec 2026, found by Francisco):
  the iPhone's keychain outlives a deleted app. `forgetEarlierInstall` then
  erases that login and the Laboratory switches, before `main()` reads them.
- "What's new" card on top of Home for people updating, until it's closed
  or its "Make a map video" is used (`lib/features/news/whats_new*.dart`,
  preference `news.seen`, `whatsNewVersion`). It had no approved design:
  built from the app's tokens. Next release: change the version and texts
  together. New users never get it.
- Saving any video opens the Saved screen, as for photos, with the same one
  question at most (reminder, then analytics, then rating from the 3rd save).
- `tool/preview/{onboarding,whats_new}_preview_test.dart` render them.

**Create screen (11 Dec 2026):** code done, on `phase-33-privacy-fixes`
too, not committed; Francisco approved it on their iPhone. Chosen from
https://claude.ai/artifact/P2ySHQcr4ai5tPFxDohBsP.
- Every post starts from the workout: `CreateScreen` (`/create?activity=`,
  `lib/features/create/create_screen.dart`). Opened by tapping a workout, by
  its reminder, or by the round Create button in the tab bar (not a tab;
  newest workout, "Change" takes another).
- It shows the workout, then Map video (only with a route) and Your photo or
  video (one picker), then templates that workout can fill (`cardsFor`: its
  sport first, free before Pro, two moving per still).
- `?activity=` goes on to See all and the previews: they show that workout's
  figures and don't ask for one. Without it (Home's carousel) they still ask.
  `startTemplate` / `startVideoTemplate` are shared by both ways.
- Templates has only templates, in Moving | Still; its two "make" cards and
  the own-video activity step are gone. Home's "+" is now "Add by hand".
- `FeaturedCard` and `TemplateTile` are in `templates/template_cards.dart`.
- `tool/preview/create_preview_test.dart` renders the screens.

**Galaxy check of phases 33–37 (11 Dec 2026):** by Claude over USB, release
build over 1.0.1 (data kept). Francisco confirmed it on the Galaxy
(11 Dec 2026).
- Found: the Android release app crashed on opening. WorkManager opens its
  Room database by reflection and R8 (AGP 9) removed the constructor; rule in
  `android/app/proguard-rules.pro`. Debug builds and tests don't show this:
  open a release build on Android before every release. 2.0.0 (4) has no
  WorkManager, so it isn't affected.
- Found: white status-bar icons on the Saved screen (no AppBar).
- Worked there: update and What's new, Create, a template video saved in
  about 12 s, an own video, Depth's model, undo, Settings. Map videos and the
  reminder were checked in an emulator with the same release build (no
  workout on the Galaxy has a route).

**Phase 38 status (iPhone Duo):** code done on `phase-38-iphone-duo`
(15 Dec 2026), from the design Francisco approved
(https://claude.ai/artifact/RJbwHsy9TJpSZTRZqAJYbL, pictures in
`design/iphone-duo/`). Francisco approved the screens in Xcode's iPhone Duo
simulator (15 Dec 2026); nobody has a real Duo, so never tried on one.
- `context.windowShape` (`lib/app/window_shape.dart`): phone, closed
  (466x678), wide (951x669), tall (669x951). It comes from the window's
  size, iPhone only; Android foldables later. Ordinary phones and Android
  keep their layouts and stay portrait.
- Wide and closed: controls are in `SideRail`, inside the 84 pt strip iOS
  keeps for the clock and camera. Wide: two halves meeting at the fold
  (`TwoPanes`, `StagePage`: picture left, controls right). Tall: bars as on
  a phone, with more columns. Half-folded while tall: the editor's picture
  is above the fold, its controls below.
- New screens: use `BarOrRail` + `StagePage` (picture and controls) or wrap
  the route in `PhoneWidth` (forms, lists).
- `HingeChannel.swift` (`run4share/hinge`) reports the hinge;
  `orientationsProvider` lets only a phone that folds turn. Info.plist is
  untouched, so the launch screen is boxed for about a second on a Duo.
- The Duo's editor shows one handle on the sticker; colour, background,
  Surface, Layer and Remove are in the right half. NEW is a dot in the rail.
- `test/app/duo_test.dart` opens every screen in all three shapes in en and
  de; `DUO_DIR=<folder>` also writes a picture of each.
- "Add by hand" on Home now lines up with the right edge, on phones too.

**Release 2.3.0 (6) (15 Dec 2026):** submitted to both stores (iPhone Duo
layouts), public on approval. New store pictures, approved by Francisco: 7
per language, made by `tool/store/render_pieces_test.dart` and
`make_store_set.py`; the App Store takes the 6.3 size, Play has only en-US
and pt-BR.
- Play's AI asset declaration: screenshots and both banners are labelled
  (Francisco). Label new ones too; each listing change asks again.
- App Store Connect carries the last What's New over: replace it. New
  pictures keep the order they are uploaded in; Play's don't.
- The AAB and the iOS upload are Francisco's steps (10 MB browser limit;
  keychain). App Store Connect has an iPhone Duo screenshot slot, empty.

**Phase 39 status (route frames):** code written 16 Dec 2026, on `main`'s
working tree, not committed, from the prototype Francisco approved
(https://claude.ai/artifact/LoS4DeaMoooSjjSKRstimm). Not yet run on a device.
- A route sticker can sit in a frame: none, square, rounded or circle
  (`RouteFrame` on `ExtraSticker`), in the route's colour, with a backing
  inside (-1 white to 1 black, the same slider as the theme sticker's
  background). The first frame starts frosted white (-0.35).
- Pro: any frame. `ExtraSticker.framed` is checked in `draftNeedsPro`, so
  anyone can try one and Share asks for Pro. Colour stays free. Real street
  maps behind the route: not wanted (Francisco, 16 Dec 2026).
- Drawn by `RouteSticker` itself (square box; the circle is as wide as the
  route's diagonal), so photos and templates get it. Video stat stickers
  don't carry frames yet.
- Saved only when set (`frame`, `backing` in the extra's JSON); older
  drafts load unframed. Tests: `test/stickers/route_frame_test.dart`.
- Controls: under the colours when a route is selected
  (`RouteFrameControls` in `style_panels.dart`).

**Phase 40 status (Add to Strava):** code written 17 Dec 2026, on `main`'s
working tree with phase 39, not committed, from the preview Francisco
approved (https://claude.ai/artifact/YaMFzMjMjKV6mZk7dY3TFm). Not yet run on
a device; analyzer clean on the changed files, tests not run here.
- Share screen: a fourth button, Add to Strava (`_Action.strava`), only for
  Strava activities (`source == strava`, Strava ID in `sourceId`) and not
  in Sticker only. NEW tag `share:strava` at 2.4.0 (`ShareActionButton`
  gained `badge`).
- Tap: saves to Photos like Save (counts for the rating sheet, one
  creation per variant), then the first times a sheet
  (`strava_steps_sheet.dart`): saved, the activity's name in the text,
  three steps in Strava (pencil, Add photos, drag first for the cover),
  "Don't show these steps again" (preference
  `share.strava.steps.hidden`), Open in Strava / Not now. Hidden: a
  snackbar names the activity and Strava opens.
- The activity's name is never on a button (Francisco: long names and
  emojis would break it).
- Why not automatic: Strava's API lets only partner apps attach photos.
- `ShareActions.openStravaActivity`: `strava://activities/<id>` first,
  then `https://www.strava.com/activities/<id>` in the browser. The web
  link alone opened only Strava's home on the iPhone (17 Dec 2026).
- The sheet sets its own dark background: a modal sheet takes the route's
  (light) theme, so Share's dark text was white on white on the iPhone.
- Analytics: `export` action `strava`; `strava_steps` (answer open /
  not_now, hide 0/1); `export_failed` reason `strava_open`.
- Steps follow Strava's help page (Dec 2026): ⋯ › Edit Activity, add the
  newest photo or video, make it the highlight for the feed. Labels in
  other languages not checked in the Strava app.
- 9:16 images go to Photos as a 4:5 Strava copy (`strava_frame.dart`:
  1080 × 1350, the whole image over a blurred, darkened copy), since
  Strava cut the top and bottom off (Francisco's iPhone, 17 Dec 2026).
  4:5 and 1:1 go as they are. My Creations keeps the original.
- Videos too (Francisco, 17 Dec 2026): `VideoAction.strava` on the
  template/map video share screen (`VideoShareBody.strava`) and the
  own-video finish screen (an extra button). Saved to Photos, then
  `continueToStrava` (shared with images; the sheet's step 2 says video).
  Videos are not reframed.

**Release 2.4.0 (7) (18 Dec 2026):** Add to Strava (phase 40) and route
frames (phase 39, checked on the iPhone by Francisco). Sent for review on
both stores 18 Dec 2026: App Store (automatic release, all users at once)
and Play production (full rollout, release notes en-US and pt-BR). Steps:
`docs/release-2.4.0.md`.
- iPhone upload without Terminal: Transporter (signed in on this Mac) with
  `build/ios/ipa/run4share.ipa`. `tool/release/ios-upload.plist` is for
  `xcodebuild -exportArchive` when a shell on the Mac is available.
- App Store Connect's main language is English (U.K.); the five What's New
  texts are pasted per language.

**Phase 41 (19 Dec 2026), from user feedback, in 2.5.0 (8); all tests pass:**
- Pinch to zoom the own photo behind the map video: `MapVideo.zoom`
  (1–4, saved only when not 1), `alignedCrop(..., zoom)`; the background
  screen pinches (scale gesture), drags at that zoom, double tap resets.
- Custom app icons (Pro), from the preview Francisco approved
  (https://claude.ai/artifact/KMEeAZE3pQsBTEuXNHsCwb): Default (free) and
  White, Black, Mono, Neon, Brasil, Run, Ride, Hike, Workout, Medal,
  Trophy (Pro). Settings › Preferences › App icon → `AppIconScreen`
  (`/settings/app-icon`); without Pro a Pro icon opens Pro.
  - Assets come from `tool/icon/app_icons.py` (Pillow + pycairo): iOS
    single-size `AppIcon-<Name>.appiconset`s listed in
    `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`; Android adaptive
    `mipmap-anydpi-v26/ic_launcher_<id>.xml`; previews in
    `assets/app_icons/`. The r4s colourways recolour the default icon;
    sport icons are Lucide glyphs.
  - Native, on `run4share/system`: `appIcon` / `setAppIcon`. iOS
    `setAlternateIconName` (iOS shows its own message). Android: the
    launcher entry moved from MainActivity to activity-aliases
    `.Icon<Id>`, only the chosen one enabled (`AppIcons.kt`). Updating
    from 2.4.0 may move or remove a pinned home screen icon once.
  - Analytics: `app_icon` (icon id); `pro_gate` feature `app_icon`.
- Photo zoom approved by Francisco on their iPhone (19 Dec 2026).
- Add to Strava on the map video's Share screen too (`MapShareScreen`):
  phase 40 had missed it; found by Francisco, 19 Dec 2026. Not yet confirmed
  on a phone.
- Start the Android app by component from adb
  (`com.run4share.app/com.run4share.run4share.IconStandard`): the launcher
  entry is an alias now.

**Release 2.5.0 (8) (19 Dec 2026):** phase 41 and Add to Strava on map
videos. 2.4.0 (7) was live on both stores by then. Sent for review on both
stores 19 Dec 2026: App Store (automatic release, all users at once, five
languages) and Play production (full rollout, en-US and pt-BR). Steps:
`docs/release-2.5.0.md`.
- Release notes (Francisco): always written as the app talking to the
  customer, with humour, like Nubank's: short paragraphs, blank lines, no
  emojis, nothing that reads like AI, under 500 characters, each language
  in its own words. 2.5.0's are the model; show Francisco the Portuguese.
- `xcodebuild -exportArchive` needs Xcode signed in and the user's Terminal;
  `tool/release/ios-upload.plist` uploads straight to App Store Connect.

- iOS 2.5.0 (8) rejected 20 Dec 2026 by an automated message: "The app
  crashed on launch", with no crash log. Never reproduced: the same build
  opened every time on Francisco's iPhone 16 Pro Max (iOS 27.3) as an
  update, and debug builds opened on clean iPhone and iPad simulators. Not
  tried: a clean install of a release build on a real phone. Build 9 is the
  same code on Flutter 3.50.3, which fixes an iOS crash while the app closes
  (flutter/flutter#195495); that it was the cause is a guess. Build 9 was
  resubmitted with a reply to Apple on 20 Dec 2026. Android stays
  on 2.5.0 (8), built with 3.50.0.
- `flutter build ipa` hangs at "Running Xcode build" while the project is
  open in Xcode: it waits for a file lock. Close it there, or build a copy
  of the project in another folder (it needs `firebase.json` too).
**Phase 42 status (alignment guides; "phase 39" on its branch):** code done on
`phase-39-alignment-guides` (21 Dec 2026), from user feedback; Francisco
approved the design on https://claude.ai/artifact/TAFRNjt57eGjUVrXxrxDVg.
Not tried on a phone yet. The editor had no guides before this (only
rotation snapping).
- Dragging any sticker (`StoryCanvas`, editable only) snaps its centre or
  edges within 6 px to: the canvas centre lines, the safe margins
  (`safeMargins`: 6 % sides, 7 % top, 12 % bottom), and the edges and
  centres of the other stickers. Once on a line, that part of the sticker
  keeps it until dragged 18 px away, unless another part comes closer to a
  line. `lib/features/editor/alignment_guides.dart`.
- Light blue lines (#4CC9FF) for the lines it is on, and the safe area
  dashed, only while a finger is on the sticker; never exported.
- One haptic tap each time a part lands on a line (iPhone light impact,
  Android `selectionClick` = clock tick). It follows the phone's own
  haptics setting; no switch in the app (Francisco).
- Rotation still snaps to 0°, 90°, 180° or 270° within 3 degrees, now with
  the same tap when it becomes straight (the approved spec).
- Tests: `test/editor/alignment_guides_test.dart`.

**Phase 43 status (Pilates; "phase 40" on its branch):** code done on `phase-40-pilates` (stacked on
`phase-39-alignment-guides`, 21 Dec 2026), from the designs Francisco approved
(https://claude.ai/artifact/DFZvWg8ng9Qz97Gi8Nby5y). Not tried on a phone yet.
- `SportKind.pilates` (after workout, before other): Strava `Pilates`, Health
  Connect / Apple Health `PILATES` (`sportTypeFor`), and a sixth type on the
  manual form. No pace, like Workout. Icon: Lucide `flower2` (Lucide has no
  Pilates or yoga figure). "Pilates" in all five languages; filter chip and
  names come with it.
- Reminders still say "workout" for Pilates: the sentences and the phones'
  own sport keys (`reminderSports`, Swift, Kotlin) were left alone.
- Pictures: Reformer Light and Mat & Ring (free), The Hundred and Prop Wall
  (Pro), drawn in `tool/art/pictures.dart` from `scenes_pilates.dart`'s
  reformer and dial; JPG by ImageMagick (`convert -quality 88`) here instead
  of `sips`. Stickers: Big Time + banana food (Reformer Light), Time &
  Calories (Mat & Ring), Big Time in the dial + heart-rate chart (The
  Hundred), Day Ticket + latte (Prop Wall, both Pro). The pale three take
  black text, as in the designs (the only templates with a colour).
  The designs' "≈ 2 croissants" became bananas: there is no croissant food.
- Videos (`lib/features/video/scenes_pilates.dart`): Carriage Glide (free;
  the carriage glides, time counts up, calories as the roundest free food)
  and Hundred Breaths (Pro; 100 dots light, then the time, kcal and average
  heart rate). The design's heart-rate line became figures: scenes have no
  chart data. New strings `sceneTheHundred` (kept in English everywhere,
  as studios say it) and `sceneBreaths`.
- Sample: 52:30, 287 kcal, about 104 bpm (`demoStreams(heartBase:)`).
- NEW tags at `2.4.0`; the free sets per sport in the tests include Pilates'
  two.

**Phase 44 status (Text; "phase 41" on its branch):** code done on `phase-41-text` (stacked on
`phase-40-pilates`, 21 Dec 2026), from the design Francisco approved on the
feedback board. Not tried on a phone yet.
- The editor's Stickers tool is now Text (Lucide `type`). Its panel: "Your
  text" (a "Type your own…" field with Aa and Add), then "For this activity":
  the labels, start time, calories ("365 kcal") and the weekday ("Sunday").
  The mood phrases and the stamps are gone from the panel; creations that
  have them still draw them (kinds kept, JSON unchanged).
- Typing screen (`lib/features/text/own_text_editor.dart`): the picture dims,
  the words show live at their canvas size; Cancel / "18 / 60" / Done; a
  size slider on the left; alignment, capitals, Pill and Shadow; 7 fonts;
  7 colours plus a hue/shade picker. 60 characters, 3 lines (`OwnTextLimit`).
  Done leaves it on the picture; a double tap on it (or its "A" handle)
  opens it again; emptied, it's removed. Capitals store the words in
  capitals.
- `ExtraKind.text` (value = the words, `ExtraSticker.look` = `TextLook`,
  saved as `textLook`: `look` was already the Surface's key), `calories`,
  `weekday`, appended. Text is free; calories and weekday are Pro like the
  start time. NEW tags at `2.4.0`.
- Fonts (OFL, `assets/fonts/OFL-*.txt`): Inter Bold, Playfair Display Bold
  Italic and Caveat Bold (static 700 cut from the variable files with
  fontTools), Archivo Black, DM Mono Medium, Pacifico.
- Typing screen over a still (Francisco, 21 Dec 2026, after trying it on
  the iPhone: the editor showing through was hard to read): the editor
  takes a still of its canvas (`RepaintBoundary` + `toImageSync`), and the
  typing screen is opaque: that still full size, blurred and dimmed to
  65 %, so the keyboard covers it rather than shrinking it. The tools sit
  on a solid strip of the keyboard's grey; the size slider is at most
  220 pt tall.
- The double tap is timed by hand in `StoryCanvas` (a GestureDetector
  double tap would delay every single tap).
- `tool/preview/text_preview_test.dart` renders the typing screen and every
  font.

**Release 2.6.0 (10) (21 Dec 2026):** phases 42–44 (built in another
session on top of 2.3.0 and labelled 2.4.0 (7) there) combined with 2.4.0
and 2.5.0 on `release-2.6.0` (Francisco). The other session planned the
release for Friday 25 Dec 2026; its store steps and 2.4.0 texts were not
used. What's new card (`whatsNewVersion` 2.6.0) keeps its text (thanks for
the feedback, own text, guides, Pilates). NEW tags for Pilates and Text are
at 2.6.0. Instagram pieces in `store/instagram/2.6.0/`, to be
scheduled only once both stores show it (Francisco will say). One set for
everyone: posts are 6 s loops with two big English words each and no
version number (Francisco: people don't read text on posts, and one set
should fit both audiences, English when words are needed); captions carry
English then Portuguese; `tool/store/frames_to_mp4.swift` encodes them
where ffmpeg isn't installed (`INSTA_ENCODER`).


**Phase 45 status (Recap):** code done on `phase-45-recap` (24 Dec 2026),
in 2.7.0 (11); Francisco approved it on their iPhone (24 Dec 2026). From the
prototype Francisco approved (`design/recap/index.html`,
https://claude.ai/artifact/PVnSbjLPuNN4XfEK8K8gSp).
- Many workouts in one 10 s video or an image, 9:16: `lib/features/recap/`.
  Six styles (Calendar, Weeks = Months for a year, Fly-through, Bloom,
  Report, Flashback), all from real routes, with their ends hidden when
  Settings says so. Opened from "More than one workout" on Create.
- Free: a month, Calendar, on a colour. The other styles and the user's own
  photo are Pro, tried by everyone; Share asks. 30, 60, 90 days and the year
  are Pro and locked: a tap opens the Pro screen, nothing is fetched or shown
  (Francisco, 24 Dec 2026: Strava's limit, and screenshots). In January the
  year is the one that just ended.
- Until this month's third workout the recap is the month before
  (`recapMonthProvider`, `RecapPeriod.lastMonth`), on Home, Create and the
  recap screen. No total on Home while older workouts may be missing.
- Home: `RecapBand` above "Your activities" (Francisco chose option C of
  three in the prototype, 24 Dec 2026): the month so far, each day filling in
  with its route. Needs 3 workouts in the month; asks Strava for nothing.
- Recap screen on phones (Francisco, 24 Dec 2026, from two options): Period,
  Sport, Style and Background are buttons under the picture and only the open
  one's choices show; Video | Image is in the app bar. A Duo keeps every row.
- Home's carousel has no template name under it on phones (Francisco, 24 Dec
  2026); cards still say it to screen readers, and an open Duo shows it.
- Create: the workout is one small line under the title (tap to change; the
  open Duo keeps the card). `RecapCard` plays the month as a big violet card;
  under 3 workouts it's the small card.
- Java: Temurin 21 in `~/.local/jdk-21`, set with `flutter config --jdk-dir`
  (Android Studio was removed to save space). The disk is nearly full: copies
  of the project for tests must leave out `build` and
  `.dart_tool/flutter_build`.
- `StravaSync.loadBackTo` loads a period in pages of 200, once; photo lists
  aren't asked for what it loaded until the person scrolls that far. Until
  everything is there no total is shown (`_Load`). Health Connect may hold
  back what's older than 30 days: the screen offers to allow it.
- Off switch: Firebase Remote Config `recap_enabled` (created, true), read by
  `recapEnabledProvider` (`lib/features/remote/`); how to use it is in
  `docs/firebase.md`. `firebase_remote_config` is pinned to 7.1.0: it must
  use the same Firebase iOS SDK as the other Firebase packages.
- My Creations: a recap has no activity (`activityId` null), settings JSON
  `recap: true` (`recapOf`), so Edit works. NEW `video:recap` at 2.7.0.
- Before release: Data safety and App Privacy change (`docs/firebase.md`).
- `tool/preview/recap_preview_test.dart` renders the styles and screens.
- Running test shards at the same time in one folder breaks the build of
  sqlite; use a copy of the project per shard.

**Release 2.7.0 (11) (24 Dec 2026):** the recap (phase 45). Sent for review
on both stores: App Store (automatic release, all users at once, five
languages) and Play production (full rollout, en-US and pt-BR; managed
publishing on, so it waits for Publish changes once approved). Steps and
status: `docs/release-2.7.0.md`. Next build 12.

## Decisions already taken (do not reopen without asking)

- Clean start: nothing from `~/development/src/run_sharing` (older
  ChatGPT-era code) is reused.
- Home is the activity list with a "Popular templates" carousel on top;
  tapping a template starts a guided flow.
- One theme = one whole sticker (metrics + layout); the theme's metric list
  is authoritative. Themes are data drawn by one renderer, so preview and
  canvas cannot differ, and the catalogue must be able to grow.
- Format chosen and cropped before editing: 9:16, 4:5 or 1:1.
- Manual activities allowed; My Creations, full Settings, sticker rotation
  and sticker-only transparent export are in scope.
- Monetisation: free app plus one cheap one-off purchase, no subscription.
- Sources: Strava first; Apple Health and Health Connect later.
- Light mode for browsing, dark for creation; brand blue #0077BD;
  Barlow Condensed + Inter, bundled (not google_fonts).
- Languages at launch: en, pt (Brazilian), es, fr, de, following the device.
- Stack: Riverpod, go_router, freezed, dio, flutter_web_auth_2,
  flutter_secure_storage, drift, photo_manager, crop_your_image, gal,
  share_plus, very_good_analysis.

## Application ID

`com.run4share.app` on both platforms (Android `applicationId`, iOS
`PRODUCT_BUNDLE_IDENTIFIER`; the RunnerTests target is
`com.run4share.app.RunnerTests`). The Kotlin namespace stays
`com.run4share.run4share`, which is only the code package and is never seen
by users.

## Answered by Francisco (14 Nov 2026)

1. Strava client secret: a small token-exchange function holds it; the app
   never contains it.
2. Strava scope: `activity:read_all` (private activities included).
3. First themes: the seven in the design's theme carousel.
4. Icons: `lucide_icons_flutter`.

Answered 15 Nov 2026 for phase 4a:
- Theme names: Inline Top, Vertical Stack, Big Distance, Poster, Heart
  Ring, Weekday, Time & Calories.
- Watermark "run4share" drawn on images now; Pro will remove it later.
- Editor bottom bar shows only Theme; Calories, Quotes, Text and Stickers
  come after phase 4b.
- No undo/redo for now.

Answered 15 Nov 2026 for phase 5:
- Instagram Stories: system share sheet until a Meta App ID exists.
- Sticker-only exports carry a small watermark; Pro removes it later.
- Share screen shows the Pro row as "coming soon".
- Edit-again from My Creations: yes, reopens the editor.

Answered 15 Nov 2026 for phase 6:
- Language row opens the phone's per-app language setting.
- Rating sheet after the 3rd saved image (rules above).
- Pro screen and purchases move to phase 7, with Play Console setup.
- Translations: review sheet for native speakers.
- Privacy policy: Claude drafts, Francisco reviews and hosts.
- Feedback goes to a GitHub issue; invite link is the Play Store URL.

Answered 15 Nov 2026 for phase 7:
- Pro = no watermark + themes added from now on; launch themes free.
  Price: US$ 2.99 tier.
- No Play Console account yet; Francisco will create it (checklist).
- App icon: the design's r4s tile.
- Claude generated the upload key; Francisco backs it up.
- Official Strava brand assets; no crash-reporting service.
- Health sources by platform (Francisco, 15 Nov): Apple Health only on
  iOS, Health Connect only on Android.

## Open questions (ask Francisco, don't assume)

Still open from design: invite reward, Effort formula.

## How Francisco works

- VS Code, tests on his Android phone; iOS verified late on his Mac.
- Wants to be asked questions rather than have things assumed.
- Never claim something works on a device until he has confirmed it.
- Strava secrets never go into the repo.
- Repo: https://github.com/FranciscoSouza/run4share.git
- Conversations in English or Brazilian Portuguese.
- Instagram (Francisco, 21 Dec 2026): one set of pictures for everyone,
  few words and in English when words are needed; each caption in English
  then Brazilian Portuguese; reels always get a track added in Instagram
  (the rendered files are silent).
