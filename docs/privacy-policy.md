# run4share privacy policy

> **Draft for review, not legal advice.** Written from what the app does
> today (phase 17, 16 Nov 2026). Francisco must review it, ideally with someone who
> knows the privacy law where the app is offered (for example the GDPR in
> the EU and the LGPD in Brazil), fill in the contact details, and host
> it before release. Update it whenever the app starts doing something
> new with data.

_Last updated: 11 December 2026 (version 2.0: optional usage and crash
reports)_

run4share turns your workouts into images you can share. This page
explains what the app does with your information. In short: **your data
stays on your phone.** run4share has no account, no ads and no tracking.
If you allow it, the app sends usage and crash reports that never
include your workouts, photos or name (see *Usage and crash reports*).

## What run4share stores, and where

Everything below is stored only on your phone, inside the app.

- **Activities.** Activities you add by hand, and activities copied from
  Strava, Health Connect or Apple Health if you connect them: name,
  sport, date and time, distance,
  duration, pace or speed, heart rate, calories and elevation, and, for
  the charts, how heart rate, pace and altitude changed during the
  activity.
- **Your images and videos (My Creations).** The images and videos you
  save or share and, for images, the settings used to make them (which
  photo, how it was cropped, the sticker theme, position and colours),
  so you can edit them again.
- **Settings.** Units, language, which format and theme you used last,
  and similar preferences.
- **Strava sign-in.** If you connect Strava, the access tokens Strava
  gives run4share, kept in your phone's secure storage (Keychain on
  iPhone, encrypted storage on Android), plus your Strava name to label
  the connection.

run4share does not send any of this to its developers or anyone else.

## Usage and crash reports (only if you allow them)

From version 2.0 the app asks once, after you first save an image:
"Help improve run4share?". Nothing is sent unless you choose **Allow**
(or turn on Settings › Help improve run4share), and you can change your
answer at any time in Settings.

If you allow it, run4share uses **Google Firebase Analytics** and
**Firebase Crashlytics** to send:

- **Which screens you open and which tools you use**, for example "a
  theme was chosen", "an image was saved", the theme's or template's
  name, the image format, the photo effect, the kind of sticker, and
  whether a workout source (Strava, Health Connect, Apple Health) is
  connected.
- **Crash reports**: what went wrong in the app, with the phone model,
  system version and app version.
- **Settings that shape how the app is used**: whether you have Pro,
  your units and the app's language.
- A random **app instance ID** that Firebase creates for this install,
  so visits can be counted. It is not linked to your name, email or any
  account, and it resets if you reinstall the app. Google also derives
  an approximate country or city from your connection.

These reports **never include** your workouts or their figures
(distance, time, pace, heart rate, calories, route or elevation), data
from Health Connect or Apple Health, your photos, images or videos, your name,
or your Strava account. run4share does not use the advertising ID (IDFA
or Android advertising ID), does not personalise ads (it has none) and
does not combine these reports with other data to track you across apps.

Google processes the reports for run4share as a data processor and keeps
them for at most 14 months (Analytics) and 90 days (Crashlytics). Legal
basis in the EU/UK: your consent, which you can withdraw in Settings.

## Photos and videos

You choose a photo in your phone's own photo picker (on Android and on
iPhone): run4share gets only the photo you pick and has no access to the
rest of your library, so it never asks for photo permission. It keeps a
copy of that photo inside the app only so you can edit the image again
later; the copy is deleted when you delete the images made with it, and
is never uploaded. When you save an image, run4share adds it to your
Photos: on Android in a "run4share" album; on iPhone it asks once for
permission to add photos, which lets it add images but not see your
library.

Videos work the same way: run4share gets only the video you pick, adds
your stats to it on your phone and never uploads it. The finished video
is kept in My Creations until you delete it. run4share works on a
temporary copy of the video you picked, deleted when you pick another
one or the next time the app starts.

**Depth** puts your stats behind you in a photo. Your phone finds who or
what stands out in the picture; the photo and the cut-out are never
uploaded. If you touch up the cut-out, your brush strokes are kept with
the image so you can edit it again. On iPhone this is part of iOS. On
Android it uses Google's ML Kit: Google Play services downloads its model
once, and ML Kit sends Google technical data for diagnostics and usage
statistics (phone model and system version, app version, device or
installation identifiers, the size of the picture, how long it took and
error codes), never the picture itself. ML Kit does this on its own,
whatever you answered under *Usage and crash reports*.

## Turning features on and off

run4share asks **Google Firebase Remote Config** which features are
switched on, so one that causes trouble can be paused without an app
update. This happens whatever you answered under *Usage and crash
reports*. The request carries a random Firebase installation ID, the
app's version, and the phone's language, country, time zone and system
version. It never includes your workouts, photos, name or accounts.

## Strava

Connecting Strava is optional. When you connect:

- You sign in on Strava's own page and choose what to allow. run4share
  asks to read your profile (only your name is used) and your activities,
  including private ones, so you can make images of them. run4share can't
  post to or change your Strava account.
- To finish signing in, and to renew access from time to time, the app
  sends a one-time code or a renewal token to a small run4share service
  hosted on Cloudflare. That service adds run4share's Strava app
  credentials, asks Strava for access tokens, and passes them straight
  back to your phone. It does not store or log them.
- The app then reads your activities directly from Strava and keeps
  copies on your phone, as described above. If an activity has photos on
  Strava, the app shows small versions of them on the activity, and when
  you pick one it downloads it to your phone to use in your image. It
  never uploads anything to Strava.

When you disconnect Strava in Settings, run4share asks Strava to revoke
its access and deletes every activity and photo it copied from Strava
from your phone. Activities you added by hand stay.

Your use of Strava is covered by Strava's own privacy policy:
https://www.strava.com/legal/privacy

## Health Connect (Android)

Connecting Health Connect is optional. run4share asks to **read** your
workouts and, for them, distance, calories, heart rate, route and steps
(the steps are read alongside each workout by the library run4share uses;
run4share doesn't use or keep them), and to read data older than 30
days. It never writes to Health Connect. The data
is read on your phone and kept in run4share's own storage, like Strava
activities; it is never sent anywhere. When you disconnect in Settings,
run4share removes those workouts and gives the permissions back. You can
also change the permissions any time in Health Connect.

run4share's use of data from Health Connect follows the Health Connect
Permissions policy, including its Limited Use requirements.

## Apple Health (iPhone)

Connecting Apple Health is optional. run4share asks to **read** your
workouts and, for them, distance, calories, heart rate and route. It
never writes to Apple Health. The data is read on your iPhone and kept in
run4share's own storage; it is never sent anywhere, and never used for
advertising. When you disconnect in Settings, run4share removes those
workouts from its storage. To stop run4share reading Apple Health, use
the Health app: Profile › Apps › run4share.

## Workout reminders

Reminders are off until you turn them on, after making a post or in
Settings. While they are on, your phone looks in Health Connect or Apple
Health for new workouts, also when run4share is closed, and shows one
notification for each, with the kind of workout, the part of the day and
the distance. On Android this needs one more Health Connect permission:
reading data in the background. All of it happens on your phone: the
notifications don't come from a server and nothing is sent anywhere. They
can show on your lock screen, as your phone's notification settings allow.
Turn them off any time in Settings.

## Purchases

run4share Pro is a one-time purchase made through Google Play or the
App Store. They handle the payment; run4share never sees your payment
details. The app only learns whether you own Pro, and remembers that on
your phone.

## Sharing

When you share an image, run4share hands it to the app you pick
(Instagram, messages, email...). What happens to it next is up to you
and that app. **Copy** puts a sticker image on your phone's clipboard so
you can paste it; any app you paste into can read it, as with anything
you copy.

## Ratings, feedback and invites

- **Rate run4share** opens the App Store or Google Play.
- **Contact us** and **Send feedback** open an email to us in your own mail app.
  Only the app's version and the kind of phone (iPhone or Android) are filled
  in; you see everything before you send it. We use your message and your
  address only to answer you.
- **Invite a friend** shares a message with a link to the app through the
  app you pick. run4share doesn't learn who you invited.

## Children

run4share is not directed at children under 13 (or the minimum age for
digital services in your country).

## Deleting your data

- Delete an image or video: My Creations, open it, delete. Copies saved to Photos
  stay in Photos until you delete them there.
- Delete an activity you added: its menu on the Activities tab.
- Delete everything Strava-related: Settings, Strava, Disconnect.
- Delete everything from Health Connect or Apple Health: Settings, the
  health source, Disconnect.
- Stop usage and crash reports: Settings, Help improve run4share, off.
  Reports already sent are kept by Firebase for the periods above, under
  a random ID that isn't linked to you; email us to ask for their
  deletion.
- Delete everything: uninstall run4share. This removes all its data from
  your phone. Images and videos you saved to Photos stay in Photos. On
  iPhone, iOS itself keeps the saved Strava login after an app is deleted;
  run4share erases it if you install it again. To remove it straight away,
  disconnect Strava in Settings before you uninstall.

## Changes

If this policy changes, the new version will be published here with a new
date, and the app will point to it.

## Contact

Run4Share, run4share.app@gmail.com
