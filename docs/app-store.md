# Publishing run4share on the App Store: the complete guide

_28 Nov 2026 · supersedes section 6 of `docs/release-checklist.md` · the store files are in `store/app-store/`_

Everything you set up, upload and answer, in order. Unlike Google Play there is **no 14-day test**: once the build is uploaded and the listing is filled in, Apple usually reviews it in 1–3 days.

## 0. What's already done in the project

- Bundle ID `com.run4share.app`, version `1.0.0`, build `1` (from `pubspec.yaml`).
- **iPhone only** (iPads run it in iPhone mode, so no iPad screenshots are needed).
- HealthKit entitlement (read only) and translated permission texts in all five languages.
- `ITSAppUsesNonExemptEncryption = false` in Info.plist: the app only uses HTTPS, so App Store Connect won't ask about export compliance for each build.
- Privacy manifest `ios/Runner/PrivacyInfo.xcprivacy`: no tracking, nothing collected.
- Rate and Invite use the App Store on iPhone, never Google Play. App Store ID `6840551673` is set (`AppLinks.appStoreId`).
- Listing texts for five languages in `store/app-store/metadata/<language>/`.
- A release archive builds (checked without signing on 28 Nov 2026).

## 1. Agreements and bank (do this first; it can take a day)

Go to **appstoreconnect.apple.com › Business** (called *Agreements, Tax, and Banking* on older pages).

1. Accept the **Paid Apps Agreement**. Without it you can't sell Pro.
2. Add a **bank account** and fill in the **tax forms** (a W-8BEN if you're not a US taxpayer).
3. Wait until the agreement shows **Active**.

## 2. Signing in Xcode (about 5 minutes)

1. Open the project: `open ios/Runner.xcworkspace`.
2. In the left sidebar, click **Runner** (the blue icon), then the **Runner** target › **Signing & Capabilities**.
3. Tick **Automatically manage signing** and choose your **Team**.
4. Xcode registers the App ID `com.run4share.app` with **HealthKit** turned on. If HealthKit shows a red error, click **+ Capability › HealthKit** once.
5. Close Xcode. The team is now saved in `ios/Runner.xcodeproj/project.pbxproj` (`DEVELOPMENT_TEAM`). Commit that change; the Team ID isn't secret.

Alternatively, paste the Team ID (developer.apple.com › Account › Membership details) to Claude Code and it sets it for you.

## 3. Create the app in App Store Connect

**Apps › + › New App:**

| Field | Value |
|---|---|
| Platforms | iOS |
| Name | `run4share` (if it's taken: `run4share: Run Stories`) |
| Primary language | English (U.S.) |
| Bundle ID | `com.run4share.app` (shows up after step 2) |
| SKU | `run4share-ios` |
| User access | Full access |

Then open **App Information** and copy the **Apple ID** (a number like `6751234567`). **Send it to Claude Code** with:

```
The App Store ID is <number>. Set it in AppLinks.appStoreId.
```

That turns Rate and Invite back on for iPhone. Do it before the build you submit.

**App Information** page:
- Subtitle: from `subtitle.txt` per language (add languages under *Localizable Information*: Portuguese (Brazil), Spanish (Spain), French, German).
- Category: **Health & Fitness**; secondary **Photo & Video**.
- Content rights: **Yes, it contains third-party content, and I have the rights** (it shows the user's own Strava data through Strava's API, under Strava's API agreement).
- Age rating: answer **None/No** to everything (no user-generated content shared inside the app, no web browsing, no gambling). Expected result: **4+**.

**Pricing and Availability:** Free, all countries (or start with the same ones as Google Play).

## 4. App Privacy

**App Privacy** page:
- Privacy Policy URL: `https://franciscosouza.github.io/run4share/privacy/`
- *Do you or your third-party partners collect data from this app?* **No, we do not collect data from this app.**
  - Why that's true: workouts, Apple Health data, photos and creations stay on the iPhone; the Strava sign-in code passes through the token Worker and nothing is stored; purchases are handled by Apple. "Collect" in Apple's sense means sent off the device and kept.

The page will then show **Data Not Collected**.

## 5. The Pro in-app purchase

**Monetization › In-App Purchases › +** (appears once the Paid Apps Agreement is active):

| Field | Value |
|---|---|
| Type | **Non-Consumable** |
| Reference name | run4share Pro |
| Product ID | `run4share_pro` (must match `lib/features/pro/pro_store.dart`) |
| Price | US$2.99 (let Apple set the other countries) |
| Display name / description (en) | *run4share Pro* / *Charts, route styles, Pro themes, templates, stickers, photo effects. No watermark. Pay once.* (description ≤55 characters) |
| Review screenshot | a screenshot of the Pro screen (any iPhone screenshot) |
| Review notes | *One payment unlocks Pro features. Restore is in Settings › Restore purchase.* |

Add the display name and description in the other four languages too (pt: *Gráficos, percursos, temas, modelos, efeitos. Sem marca d'água.*).

The first in-app purchase is reviewed together with the app: on the version page (step 7), under **In-App Purchases and Subscriptions**, add `run4share_pro` before submitting.

**Sandbox tester** (to buy Pro for free in TestFlight): Users and Access › **Sandbox** › Test Accounts › +, with an email you don't use for a real Apple ID. On the iPhone: Settings › Developer › Sandbox Apple Account (or just buy in the app and sign in with it when asked).

## 6. Build, upload and test with TestFlight

1. Build the signed package (from the run4share folder):
   ```bash
   flutter build ipa --release --dart-define-from-file=config/strava.json
   ```
   It writes `build/ios/ipa/run4share.ipa`. (Laboratory stays hidden: there's no `LAB` in the config.)
2. Upload it with the **Transporter** app (free on the Mac App Store): sign in, drag the `.ipa` in, **Deliver**. Or open `build/ios/archive/Runner.xcarchive` in Xcode › Organizer › **Distribute App › App Store Connect**.
3. After 10–30 minutes it appears under **TestFlight**. Add yourself to **Internal Testing** and install the **TestFlight** app on your iPhone.
4. Test on the iPhone, especially what the simulator can't do:
   - **Apple Health:** connect, see your real workouts, a chart sticker from one.
   - **Strava:** connect and see activities (only your own account works until Strava reviews the API app).
   - **Photos:** pick a photo, save an image to Photos (it asks to add photos once; the image appears in Recents, there is no album on iPhone).
   - **Share** to Instagram Stories; **Copy** the sticker and paste it into Instagram.
   - **Pro:** buy with the sandbox account, check the watermark goes, delete and reinstall, **Restore**.
   - Settings: privacy policy, language; the onboarding status bar is readable.
5. Take the **8 screenshots** on the iPhone (side button + volume up), in this order:

| # | Capture (in `store/app-store/captures/en-US/`) | Caption (en) |
|---|---|---|
| 1 | Home with the templates carousel | Make posts like these |
| 2 | Editor, route sticker selected | Your photo. Your stats. |
| 3 | Finished image: heart-rate chart | Charts from your real data |
| 4 | Finished image: phrase and start time | Make it yours |
| 5 | Finished image: Record label and route | Your route, your records |
| 6 | Finished image: race bib and splits | Themes for every run |
| 7 | My Creations | Every image, kept for you |
| 8 | Connect Strava | Connect Strava or Apple Health |

   Finished images (exported from the app, not screen captures) are drawn as cards instead of inside a phone. The set above was chosen on 29 Nov 2026 from Francisco's iPhone captures.

   AirDrop them to the Mac and save them as `store/app-store/captures/en-US/1.png` … `8.png` (Photos exports HEIC by default: choose *File › Export › PNG*, or ask Claude Code to convert them). Then:
   ```bash
   python3 tool/store/make_play_screenshots.py --apple
   ```
   It writes `store/app-store/screenshots/6.3/<language>/1–8.png` (1206 × 2622) and `store/app-store/screenshots/6.9/<language>/1–8.png` (1320 × 2868). App Store Connect's main slot, *iPhone with Dynamic Island (medium display)*, takes the **6.3** set; the 6.9 set is for *View All Sizes in Media Manager* if it asks for the large display.

## 7. The version page (1.0) and submitting

On **iOS App › 1.0 Prepare for Submission**, for each language (switch it top right; the primary language is English (U.K.), which uses the `en-US` files):

| Field | File in `store/app-store/metadata/<language>/` | Limit |
|---|---|---|
| Screenshots (iPhone with Dynamic Island, medium) | `store/app-store/screenshots/6.3/<language>/1–8.png` | 1–10 |
| Promotional text | `promotional_text.txt` | 170 |
| Description | `description.txt` | 4,000 |
| Keywords | `keywords.txt` | 100 |
| Support URL | `support_url.txt` | |
| Marketing URL | leave empty | |

Then, once for the version:
- **Build:** choose the TestFlight build you tested.
- **In-App Purchases:** add `run4share_pro`.
- **Copyright:** `2026 Run4Share` (or your name).
- **App Review Information:** your name, phone and run4share.app@gmail.com. **Sign-in required: No.** Notes:

> No account or sign-in is needed. To try the app: tap + on Home to add an activity by hand, pick any photo, choose a theme, then Share. Apple Health is optional and read only (workouts, heart rate, routes) to draw the images; nothing is written to Health and nothing leaves the device. Strava is an optional source: Strava limits new API apps to the developer's own account until Strava's review, so connecting a reviewer's Strava account may show an athlete-limit message; every feature works with manual activities or Apple Health. Pro is a one-time non-consumable purchase (run4share_pro); Restore is in Settings › Restore purchase.

- **Version release:** *Manually release this version* (so you choose the day), or automatically.

Click **Add for Review › Submit**. You get an email at each step; review usually takes 1–3 days.

**If it's rejected:** the message in App Store Connect › *App Review* says which guideline. Paste it to Claude Code. The usual first-app issues are HealthKit wording (2.5.1), screenshots (2.3.3) or a feature the reviewer couldn't use (2.1).

## 8. Every later update

1. Raise `version:` in `pubspec.yaml` (e.g. `1.0.1+2`) and `AppInfo.version`; the build number must always go up.
2. `flutter build ipa --release --dart-define-from-file=config/strava.json`, upload, test in TestFlight.
3. App Store Connect › **+ Version**, fill *What's New*, choose the build, submit.
