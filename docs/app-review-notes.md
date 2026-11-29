# App Review notes (answer to Guideline 2.1, 29 Nov 2026)

Apple asked for six things in the App Review Information › **Notes** field.
The text between the lines goes into that field as it is (under 4,000
characters, the field's limit). Replace `<RECORDING LINK>` first.

---

1. SCREEN RECORDING
Recorded on an iPhone 16 Pro Max running the latest iOS, from launching the app: <RECORDING LINK>
It shows: first launch and introduction, adding an activity by hand, connecting Apple Health, picking a photo, cropping, choosing a theme and styling the sticker, saving to Photos and sharing, My Creations, buying Pro (sandbox) and Restore purchase.
The app has no account registration or login of its own, so there is no account to delete. It has no user-generated content shared with other users: images are made and kept on the iPhone, and leave it only when the user saves or shares them through the system share sheet.

2. PURPOSE AND AUDIENCE
run4share is for runners, cyclists, walkers and hikers who post their workouts on social media. It turns a workout's stats (distance, time, pace, heart rate, route, elevation) into a sticker placed over one of the user's own photos, so they can share a good-looking image to Instagram Stories or elsewhere in a few taps instead of combining screenshots by hand. Everything is made on the iPhone.

3. HOW TO USE IT (no login, no sample files needed)
- First launch shows a four-page introduction; tap Skip or Get started.
- Home › Add activity manually: enter a sport, distance and duration, Save. This works on any iPhone without Health data or accounts.
- Tap the activity › pick any photo › choose 9:16, 4:5 or 1:1 and crop › Next.
- Editor: Theme changes the sticker; drag, pinch and rotate it; tap it for text colour and background.
- Share: Save to Photos, Instagram Stories or More (system share sheet), or Sticker only for a transparent PNG. Saved images appear in My Creations.
- Home's templates carousel starts the same flow with a ready design.
- Optional sources: Settings › Workout sources › Apple Health (read only: workouts, distance, calories, heart rate, routes; nothing is written to Health). Strava is also offered, but Strava limits new API apps to the developer's own account until Strava's own review, so a reviewer's Strava account may be refused; every feature works with manual activities or Apple Health.
- Pro: one non-consumable In-App Purchase, run4share_pro, submitted with this version. It removes the watermark and unlocks Pro themes, templates, extra stickers, data stickers (route, charts, splits, shoe) and photo effects. Buy it in Settings › Purchase, or from any Pro item; Settings › Restore purchase restores it. Without Pro, Pro items can be tried in the editor and Share asks for Pro.

4. EXTERNAL SERVICES
- Apple HealthKit (optional workout source, read only).
- Strava API (optional workout source, OAuth sign-in in a browser sheet).
- A small Cloudflare Worker we run, used only to exchange Strava's sign-in code for a token so the app never contains the Strava client secret. It stores nothing.
- Apple StoreKit for the In-App Purchase.
- System share sheet and Photos (add-only) for sharing and saving.
- GitHub Pages hosts the privacy policy and support page.
No analytics, advertising, tracking, AI services or other data providers. No personal data leaves the device except the Strava sign-in exchange above.

5. REGIONAL DIFFERENCES
None. The app works the same in every region where it is available (China mainland is not offered). It follows the iPhone's language: English, Portuguese (Brazil), Spanish, French and German.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not a regulated industry: run4share is not a medical device and makes no health claims; it only displays workout figures the user already has. Strava data is shown under the Strava API Agreement, with Strava's official, unmodified brand assets, and only to the athlete who connected. Fonts (Barlow Condensed, Inter) are under the SIL Open Font License; icons are Lucide (ISC licence). All illustrations were made for the app.

---

## Screen recording: what to film

Apple wants it on a physical device, latest iOS, **starting with the app's
launch**. Use the TestFlight build (same as the submitted one) so the Pro
purchase goes through the sandbox and nothing is charged.

Before recording:
1. Delete run4share from the iPhone and install it again from TestFlight, so
   the introduction shows (it appears only on a true first launch).
2. Turn on Do Not Disturb so notifications don't appear in the video.
3. Have a sandbox tester signed in (Settings › Developer › Sandbox Apple
   Account), or sign in with it when the purchase asks.
4. Control Center › Screen Recording (add it in Settings › Control Center
   if it isn't there).

Film, in order (3–5 minutes is plenty):
1. Home screen › tap the run4share icon (the launch must be in the video).
2. Introduction: swipe through the four pages › Get started.
3. Home › Add activity manually › a Run (e.g. 10 km, 50:00) › Save.
4. Settings › Workout sources › Apple Health › connect › allow in the
   Health sheet › back to Home, show the imported workouts (skip if the
   phone has none, the notes say it's optional).
5. Tap an activity › pick a photo › choose Story 9:16 › crop › Next.
6. Editor: change theme twice, drag/pinch/rotate the sticker, change text
   colour and background.
7. Share › Save to Photos (allow adding) › Saved screen. Then More, to show
   the share sheet, and cancel it.
8. My Creations tab › open the image › show Share again / Edit / Delete.
9. Back in the editor, try a Pro item (e.g. a Pro theme) › the Pro screen ›
   buy with the sandbox account › the watermark disappears.
10. Settings › Restore purchase.
11. Optional: Settings › Workout sources › Strava, to show the connect screen.

Where to put it: App Store Connect › the version › App Review Information
› **Attachment** (upload the .mov/.mp4), and say "attached" in the notes;
or upload it to iCloud Drive / Google Drive / unlisted YouTube with a link
anyone can open, and paste the link in place of `<RECORDING LINK>`.

Then **Update Review** / resubmit. The build itself doesn't need to change.
