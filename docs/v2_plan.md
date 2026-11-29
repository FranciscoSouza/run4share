# run4share v2: plan

_29 Nov 2026 · drafted while v1.0.0 is in App Review · questions answered by Francisco the same day · nothing built yet_

v2 ships as **2.0.0** on Android and iPhone together, after v1 is live on both stores.
Work happens on one branch per phase, cut from `main`. v1 fixes, if App Review or users need any,
go out as 1.0.x from `main` and are merged forward.

Questions for Francisco are marked **Q**. Each has a recommendation, but nothing is assumed until he answers.

## Phases

| # | Phase | What it delivers |
|---|---|---|
| 21 | Quick wins | Scroll to top, the editor opens on its toolbar, the Home carousel is tap-only and smooth |
| 22 | Analytics | Firebase Analytics across the app, a consent prompt, updated privacy texts |
| 23 | Free tier and "New" | One free sticker, one free data sticker and B&W free; the NEW badge system |
| 24 | New stickers | Pills theme, Logbook theme (dotted list), Day Ticket theme, horizontal km splits |
| 25 | Calories as food | Effort translated into burgers, milkshakes, coffees and so on |
| 26 | Photo styles | Two new Pro effects |
| 27 | Instagram direct | A Stories button with the #run4share hashtag |
| 28 | v2 release | 2.0.0, What's New, store screenshots, privacy labels, both stores |

Analytics comes second, so every later feature is measured from its first day.

---

## 21 · Quick wins

**Scroll to top.** Recommended approach (the standard on both platforms; Instagram and Strava do the same):
- Tapping **Activities** in the tab bar while already on Activities scrolls the list to the top, animated.
  Today `app_shell.dart` only resets the branch's route (`initialLocation`).
  A second tap at the top does nothing.
- On iPhone, tapping the **status bar** also scrolls to the top (the iOS convention). The list needs to use the primary scroll controller.
- The same applies to **My Creations**.

Not chosen: tapping the page header. Nobody knows to try it, and the header is already a row of controls.

**Editor opens on the toolbar.** After the crop step, the editor shows the photo with the toolbar (Theme · Stickers · Your data · Photo) and no panel open. Today `_panel` starts as `_Panel.themes`.
- The theme sticker is still placed automatically (the last theme used, or the template's), so the image is never empty.
- No extra first-time hint: the four labelled tools on screen are the hint (the planned one-time pulse was dropped while building it).

**Home carousel: tap to use.**
- Remove the "Use this template" button.
- Tapping the centre card opens the template preview, as it does today. Tapping a side card brings it to the centre.
- The name and "what" line stay beside the card. The freed space goes to the card or to the list.

**Q1.** Should tapping the centre card skip the preview and go straight to choosing an activity? Recommendation: keep the preview. It shows what the template needs, and it is where Pro templates explain the badge.

**Carousel smoothness.** Likely causes, all in `featured_templates.dart`:
1. Every card wraps a live `StoryCanvas` (photo plus sticker plus charts) in `Opacity`. On each animation frame that means an offscreen layer per visible card.
2. The template JPGs are decoded at full size (1080 × 1920) for cards about 150 px wide.
3. Nothing isolates the cards' painting from the page's animation.

Fixes:
- Put `RepaintBoundary` around each card.
- Decode the pictures at card size (`ResizeImage`).
- Replace `Opacity` with a cheap scrim, or with `FadeTransition` driven by the page position.
- Check auto-advance in a **profile build** on the Galaxy S22 with DevTools' frame chart, before and after. Target: no frame over 16 ms during a swipe or auto-advance.

---

## 22 · Analytics

**Firebase or Google Analytics?** For a phone app they are the same product. Google Analytics for apps *is* Firebase Analytics: you add the `firebase_analytics` package, and the data appears both in the Firebase console and in a Google Analytics 4 property linked to it. So the choice is **Firebase Analytics**. It is free with no event limit (Spark plan). Its limits are 500 distinct event names, 25 parameters per event and 25 user properties.

**What changes for privacy.** This matters because v1 promises "nothing collected".
- **App Store › App Privacy** changes from *Data Not Collected* to: Usage Data (Product Interaction), Identifiers (Device ID: Firebase's app-instance ID), Diagnostics. All marked **not linked to you** and **not used for tracking**.
- **Google Play › Data safety** changes the same way: "App interactions" and "Device or other IDs", for analytics, not shared.
- **Privacy policy** gets a new section. Store texts that say "nothing leaves your phone" are reworded to be accurate.
- **No advertising ID.** Set `GOOGLE_ANALYTICS_ADID_COLLECTION_ENABLED` to false and don't link AdSupport, so the app doesn't need App Tracking Transparency. Firebase brings the Android `AD_ID` permission back; remove it in the manifest with `tools:node="remove"`. The v1 release check was "no AD_ID", and it stays that way.
- **Health data never goes to analytics.** Apple 5.1.3 and the Health Connect policy forbid it. Events record *what the user did*, never workout values: no distances, heart rates, routes, names or photos.
  - Allowed: `source: strava | manual | apple_health | health_connect` and `sport: run | ride | ...`.

**Q2. Consent.** In the UK and EU, analytics needs consent before it starts (PECR and GDPR). Recommendation:
- A one-time "Help improve run4share" question on the last onboarding page, or on Home for people updating from v1, with **Allow** and **No thanks**.
- A switch under **Settings › Privacy**.
- Collection stays off until the answer is Allow (`setAnalyticsCollectionEnabled(false)` by default).
- The alternative, on by default outside the EU and UK, gets more data but adds work and risk.

**Q3. Crash reports.** Should Firebase Crashlytics come too? It is free, and it is the only way to see crashes like v1's Save crash without the phone in hand. Phase 7 chose "no crash-reporting service". Recommendation: yes, under the same consent.

**What gets tracked.** One `Analytics` interface (with a fake in tests), called from features. Never call Firebase directly.
- **Screen views:** automatic, from a go_router observer. Screen names come from the route names, so the user journey shows in the funnel and path reports.
- **Events** (names in snake_case, ≤ 40 characters):

| Area | Events |
|---|---|
| Onboarding | `onboarding_page` (page), `onboarding_done` (skipped: bool), `onboarding_see_pro` |
| Sources | `source_connect` / `source_connected` / `source_failed` / `source_disconnect` (source), `sync_done` (source, new_count bucket) |
| Home | `template_carousel_swipe`, `template_open` (template_id, from: home / see_all), `activity_open` (source, sport), `activity_add_manual`, `scroll_to_top` |
| Create | `photo_picked` (from: library / strava), `format_chosen` (format), `editor_open` (via: activity / template), `theme_chosen` (theme_id, pro), `sticker_added` (kind), `data_sticker_added` (kind), `photo_effect` (effect), `sticker_style` (what: colour / background) |
| Share | `share_open`, `export` (action: save / instagram / more / copy, mode: full / sticker, format, theme_id, extras_count), `export_failed` (reason) |
| Pro | `pro_gate` (feature that asked), `pro_screen`, `purchase_start`, `purchase_done`, `purchase_failed` (reason), `restore` |
| Creations | `creation_open`, `creation_share_again`, `creation_edit_again`, `creation_delete` |
| Settings | `settings_tap` (row), `rate_prompt` (answer), `invite_share`, `language_open` |
| Analytics | `new_badge_seen` / `new_item_used` (item_id), for phase 23 |

- **User properties:** `is_pro`, `sources` (e.g. `strava+health`), `units`, `app_language`.

**Setup (Francisco):** create a Firebase project (free), add the Android and iOS apps, and download `google-services.json` and `GoogleService-Info.plist`. These identify the project but aren't secret. Claude Code wires them in with `flutterfire configure`. Debug builds send to a separate debug view, so testing doesn't pollute the numbers.

---

## 23 · Free tier and "New" badges

**Free for everyone (Francisco):** at least one sticker, one "Your data" sticker and Black & White. The rest stays Pro.

**Q4.** Which ones are free? Recommendations:
- **Sticker:** the automatic **labels** (Record, Long run, Race day, Sub-X). They're the most personal ("I did something"), and seeing one makes people want the rest.
- **Your data:** the **route**, neon style only (glow and dotted stay Pro). It's the most shared thing on running Instagram, and every free post that carries it advertises the app.
- **Photo:** Black & White free. High contrast and the two new styles (phase 26) are Pro.

How it works: a `free: true` flag per catalogue item, read by `draftNeedsPro`. Free items lose their PRO badge, and Share no longer asks for Pro when only free items are on the image.

**"New" badges.**
- Every theme, sticker, data sticker, template and photo effect gets an optional `addedIn: '2.0.0'`.
- A small **NEW** tag shows on its tile (editor panels, Home carousel, See all, the toolbar button that holds it) until the user has **used it once**, or for **30 days after first opening the version that added it**, whichever comes first.
- Used items are stored as a preference.
- One shared `NewBadge` widget, next to `ProBadge`. When both apply, NEW wins on the tile and PRO shows on use, so the tile isn't crowded.

**Q5.** Is "until used, at most 30 days" right? The alternative is "until the next version".

---

## 24 · New stickers

From Francisco's examples. Built in run4share's own style: no Instagram or Strava logos, and no copies of other apps' artwork. A sport icon (Lucide) or the small run4share mark takes the logo's place.

| Item | Kind | Shows | Needs |
|---|---|---|---|
| **Pills** | Theme (new layout `pills`) | Outlined capsules that wrap: date, sport icon, DISTANCE, PACE, TIME, CAL, AVG HR, and Strava's RELATIVE EFFORT when present. Only the pills the activity has data for. | Distance and time |
| **Logbook** | Theme (layout `logbook`) | A title, then rows "Distance ······ 10.02 km" with dotted leaders: distance, pace, time, calories, avg HR, elevation, effort | Distance, time, rate |
| **Day Ticket** | Theme (layout `ticket`) | Outlined tag with a torn bottom edge: sport icon, weekday large, date small (a cousin of Weekday and Receipt) | Date only, so it works for any activity |
| **KM Splits (bars)** | Your data, a second splits style | Horizontal bar per km, length by pace (fastest longest), time at the right, the partial last km labelled "0.1" | Splits |

- Themes are data, so all four go through the one renderer (`sticker_view.dart`). The text-colour and background controls work on them as on the others.
- **Relative Effort:** Strava's `suffer_score` from the activity detail, stored as a new column (schema 7). Health sources have none, so the pill is left out for them.

**Q6.** Free or Pro? Recommendation: **Pills free** (it's the simplest and most shareable), Logbook and Day Ticket **Pro**, Splits bars Pro like the other data stickers.

**Q7.** Any names you prefer? These are working names.

---

## 25 · Calories as food

"343 kcal = 1.5 burgers 🍔". A data sticker (needs calories) that turns calories into something funny.

| Food | kcal each | Lucide icon |
|---|---|---|
| Banana | 105 | `banana` |
| Milkshake | 350 | `milk` (or the closest Lucide icon) |
| Burger | 500 | `hamburger` |
| Can of soda | 140 | `cup-soda` |
| Coffee (latte) | 190 | `coffee` |
| Cupcake | 300 | `cake-slice` |
| Pizza slice | 285 | `pizza` |
| Doughnut | 250 | `donut` |

- Generic foods, no brands. Figures are rounded averages; the sticker says "≈".
- Amounts are rounded to halves ("≈ 1½ burgers"). Under ½ it says "½ a banana". Very large amounts stay honest ("≈ 14 bananas").
- Food names are plural-aware in all five languages (ARB plurals).
- In the editor, the sticker's panel shows the foods as a row of icons to pick, like the examples. **Surprise me** picks the one that gives the funniest round number.
- Text colour and backing work as on other stickers.
- This also answers the user-facing half of the open "Effort formula" question. A real effort score stays open.

**Q8.** Free or Pro? Recommendation: free with two foods (banana and burger), the rest Pro. It's the kind of sticker people share for laughs, so it spreads the app.

**Q9.** "Beer" is fine in the UK and Brazil, but the stores' age rating asks about alcohol references. A cartoon pint is "infrequent/mild" at most and should keep **4+** on the App Store, though it may become 12+. Keep it, or swap it for a milkshake?

---

## 26 · Photo styles (Pro)

Today's effects are colour matrices applied to the background only (`photo_effect.dart`). Recommended two, both doable as colour matrices, so editor, thumbnails and export stay identical:
1. **Film:** warm tint, lifted blacks, slightly lower saturation (the faded analogue look popular on running posts).
2. **Duotone:** shadows in deep navy, highlights in the brand blue's light tint. It makes any photo look on-brand and keeps white stickers readable.

Alternatives, if you prefer: **Golden hour** (warm and bright), **Night** (cool and dark, good under neon routes), **Vignette** (darkened corners; needs a gradient, not just a matrix).

**Q10.** Film and Duotone, or another two?

---

## 27 · Instagram direct share

> **Simplified (Francisco, 29 Nov 2026):** no Meta integration and no App ID. The Instagram Stories button keeps the system share sheet; before it opens, the app copies **#run4share** to the clipboard and says so, to paste into the story. Nothing is drawn on the image: the watermark stays "run4share". The rest of this section is kept for reference only.

**What Instagram allows:**
- **Stories:** Instagram's "Share to Stories" opens the Stories camera with our image. It can be either the **whole image as the background** or the **sticker alone as a movable sticker** over a photo the user picks in Instagram (nice for sticker-only mode).
  - It needs a free **Meta App ID**: a Meta developer account and an app, no review needed for this.
  - Android uses the `com.instagram.share.ADD_TO_STORY` intent. iPhone uses the `instagram-stories://share` URL scheme with the pasteboard, plus `LSApplicationQueriesSchemes`.
- **Captions and hashtags can't be prefilled.** Instagram stopped allowing prefilled captions years ago, for both Stories and feed posts. So **#run4share** gets there in two ways:
  1. Before opening Instagram, the app copies "#run4share" to the clipboard and says "#run4share copied: paste it in your caption." It's one tap to paste.
  2. Optionally, a small **#run4share** in the watermark spot. Pro users can turn it off, like the watermark.
- **Feed posts:** the system share sheet (More) stays, with "Instagram" in the list. Instagram's feed-share intent also takes no caption.

The "Instagram Stories" button on the Share screen changes from the share sheet to this direct path. When Instagram isn't installed it falls back to the sheet. The button uses a neutral Stories icon, never Instagram's logo.

**Q11.** Should #run4share be drawn on the image (where the watermark is), or only go to the clipboard? Recommendation: on the image for free users (it replaces the plain "run4share" watermark, so it's not extra clutter), off for Pro, and on the clipboard for everyone.

**Setup (Francisco):** create the Meta developer account and app, and send Claude Code the App ID. It isn't secret; it goes in the app config.

---

## 28 · v2 release

- Version **2.0.0** (build number up on both stores). `AppInfo.version` follows.
- **What's New** text in five languages, in the store files.
- New screenshots featuring the new stickers and calories-as-food. Run `make_play_screenshots.py` for Play and `--apple`.
- **App Privacy** (App Store) and **Data safety** (Play) updated for analytics *before* submitting. The privacy policy page is rebuilt with `tool/policy/build_policy.py`.
- Translation review sheet exported for the new strings (`tool/translations.py export`).
- Both builds confirmed on Francisco's phones (Galaxy S22, iPhone 16 Pro Max), then submitted together.

## Decisions (Francisco, 29 Nov 2026)

Every question took the recommendation:

| Q | Decision |
|---|---|
| Q1 | Tapping the centre card opens the template preview, as today |
| Q2 | Analytics is opt-in: asked once, with a switch in Settings, off until Allow |
| Q3 | Crashlytics is added, under the same consent |
| Q4 | Free: automatic labels, route (neon style only), Black & White |
| Q5 | NEW shows until the item is used, at most 30 days |
| Q6 | Pills is free; Logbook, Day Ticket and KM Splits bars are Pro |
| Q7 | Names kept: Pills, Logbook, Day Ticket, KM Splits |
| Q8 | Calories as food: banana and burger free, the other foods Pro |
| Q9 | No beer: a milkshake instead, so the age rating stays 4+ |
| Q10 | Photo styles: Film and Duotone |
| Q11 | ~~#run4share drawn on the image for free users~~ Replaced 29 Nov 2026: #run4share is only copied to the clipboard, when sharing to Instagram Stories (no Meta integration) |

Accounts Francisco creates: a **Firebase project** (phase 22) and a **Meta developer app** (phase 27). Both are free.
