# Depth and video: plan

_8 Dec 2026 · draft for Francisco's adjustments · nothing built yet_

Design (15 app screens and 7 moving video templates): https://claude.ai/artifact/PxNLnHbAmVgbz6cL2SK89W

**Goal:** let people make the posts they now assemble by hand in Instagram and CapCut, in a few taps,
with their own workout data. **Video first, then depth on photos (Francisco, 8 Dec 2026).**

Questions are marked **Q**, each with a recommendation. Nothing is assumed until Francisco answers.

## What the references do

| Reference | Effect | What it needs in run4share |
|---|---|---|
| [DNVtIAzRWhV](https://www.instagram.com/reel/DNVtIAzRWhV/), [DLYpEEAsSZU](https://www.instagram.com/reel/DLYpEEAsSZU/) | Stats card tucked behind the shoes | Cut-out of **any subject**, not only people; a layer per sticker |
| [Db9T8lBzuwb](https://www.instagram.com/reel/Db9T8lBzuwb/) | Black-and-white photo, runner in colour, route looping around them | Cut-out + the existing Black & White effect + a sticker drawn partly in front |
| [DL_syDnTUnj](https://www.instagram.com/reel/DL_syDnTUnj/) | Distance counts up, then stats look painted on a wall, video | Skew, multiply blend and slight blur (no AI); count-up; video export |
| [DLm1sbszX4Q](https://www.instagram.com/reel/DLm1sbszX4Q/) | Distance counts up while clouds drift in front, video | Video export; "bright, pale pixels go in front" (a shader, probably no AI) |

The three attached MP4s could not be opened (macOS blocked the Photos temporary folder), so they are
not analysed yet.

**RunCut**, from its site and App Store page: animated 3D route recaps, and live stats synced to a
recorded clip. On a user's own clip it shows a stats list, the route with a live position, splits, a heart-rate gauge
and chart, and a round map. Francisco wants the same for people's own videos (8 Dec 2026); run4share already has the
route, splits and chart stickers. Its pages don't mention stats *behind* the person: that is the gap to own. Maps and
3D flyovers need a map provider and are not proposed.

## Is it possible?

Yes, and on the phone: no server, no cost per image, and the photo or video is never uploaded.

- **Photos: good fit.** `StoryCanvas` already draws preview, thumbnails and export. It gains one layer:
  photo → stickers behind → cut-out → stickers in front.
- **Video with stats on top: feasible, a bigger job.** The app has no video code today. Picking, playing,
  trimming and encoding are all new, with native code on both platforms.
- **Video with stats behind a moving person: uncertain.** The cut-out must run on every frame and not
  flicker. It gets a trial first and is only promised if the trial looks good.

## Phases

| # | Phase | Delivers | Size | Risk |
|---|---|---|---|---|
| 29 | Your own video | Pick, trim, crop, choose the stats, whole-workout figures, save and share | Large | Encoding, HDR clips, long exports |
| 30a | Live stats and motion | Match the clip to the workout, figures that follow the clip, count up, fade in, behind the clouds | Large | Matching the time; preview and export must match |
| 30b | Video templates | A Videos section in Templates with 7 moving templates | Medium | Each scene must draw the same in preview and export |
| 31 | Surface | Painted and Light looks, tilt and turn, on videos and photos | Medium | Blending must match on both platforms |
| 32 | Depth | On photos: Behind you, Weave, Colour pop, layer per sticker, touch-up | Medium | Cut-out quality on the Galaxy |
| 33 | Video depth | Behind a moving person, if the trial passes | Large | Flicker, speed, heat |

Each phase ends with a build Francisco confirms on his phone. Phases 29 to 30b make the first release worth
announcing: 30a gives the clouds reel, 31 the wall reel. Neither needs a cut-out, which is why they come before Depth.

## 29 · Your own video

**Screens:** the row "Your own video, from gallery to post": 1 Pick a video, 2 Choose the moment, 4 Choose your stats,
5 The finished video. Step 3, Match it to the workout, comes with live stats in 30a.

- Starts from "Use your own video" at the top of Templates › Videos, or from an activity as photos do today.
- **The user chooses the stats (Francisco, 8 Dec 2026):** Distance, Time, Pace (Speed on rides), Heart rate, Climb,
  Route, Splits, HR chart. Only what the workout has is offered. Each can be moved, resized and recoloured like today's
  stickers.
- This differs from the rule "one theme = one whole sticker with a fixed metric list". It applies to videos only;
  photos keep their themes unless Francisco says otherwise (Q8).

- The photo step offers photos **and** videos through the same system picker, so no new permission.
- Trim to 15 seconds at most, crop to 9:16, 4:5 or 1:1. Output 1080 wide, MP4 (H.264), 30 fps.
- Original sound on or off. No music in the app: licensing. People add it in Instagram.
- **Build:** Flutter draws the stickers as transparent images with the same `StoryCanvas`; native code lays them
  over the clip. Android: Media3 Transformer. iPhone: AVFoundation with Core Image. One sticker renderer stays
  the rule.
- My Creations stores videos too, with a play mark (built without a schema change). Edit again for videos is not built:
  it would mean keeping the picked clip.
- Watch for: iPhone HDR clips (colours must be converted), rotated clips, 4K sources, storage use, the app
  going to the background during an export.

**Trial first (before any UI):** one fixed sticker image laid over real clips on both phones: an iPhone HDR clip,
a Galaxy clip, a 4K clip, a landscape clip and one sent through WhatsApp. Go on if colours, rotation and sound come
out right and a 15-second clip exports in about 30 seconds or less.

## 30a · Live stats and motion

**Removed, 8 Dec 2026 (Francisco):** live stats and matching. Own videos always show the whole workout's stats, with more
of them to choose from. The live and matching parts below are kept only as history.

**Status, 8 Dec 2026:** live stats, matching, Motion and "Make it move" for photos are built. Template videos
open in the editor, with themes, stickers, data and effects. Behind bright areas still needs trying on real sky clips.

**Screens:** 3 Match it to the workout, 4 Choose your stats (Live in the clip), Motion.

- **Live in the clip / Whole workout.** Live shows the figures at that moment of the workout, changing as the clip plays:
  a dot on the route, the chart drawn up to now, only the splits done so far. Whole workout shows the final totals.
- **Matching:** the clip's recording time against the workout's start (`startUtc`, already stored). The user can slide it.
  Clips sent through chat apps often lose their time; then the user slides to the moment. Whole workout always works.
- Live needs recorded data (`ActivityStreams`). Manual activities get Whole workout only.
- Data detail: streams are cached as 200 slices, about 16 seconds each on a 54-minute run. That is too coarse for
  second-by-second figures, so the part around the clip is fetched again in full and cached.
- In an 8-second clip the live distance moves by only about 0.02 km. Count up is the livelier choice for short clips.

- **Count up** (distance runs from 0 to the final figure, then the other stats appear), **Fade in**, **Still**.
- One marker sets when the stats appear.
- Flutter renders only the frames that change, then the last one is held, so a longer clip costs little more.
- Also for photos: "Make it move" exports a still photo with a count-up as a 6-second video. It reuses everything
  here.
- **Behind bright areas** (first called Behind the clouds): bright, pale pixels are drawn in front of the stats. Good against blue sky; wrong on
  white walls or overcast days, so it is a switch, off by default.
  It needs a shader on each platform, so it is tried on 3 sky clips first.

## 30b · Video templates

**Screens:** Templates: Videos, Template preview, and the seven templates.

Templates gets two sections, **Videos** (first) and **Photos**, with the same sport filter. A video template is a finished
6-second scene: choose an activity, then save or share. Nothing to film or trim.

| Template | Sport | What moves | Needs | Suggested |
|---|---|---|---|---|
| Above the Clouds | Run | Distance counts up while clouds pass in front | Distance, time | Free |
| Lift Off | Workout | A barbell lifts the workout time, then calories count up | Time | Free |
| Road to the Summit | Hike | The trail climbs to the peak as the metres count, then a flag | Elevation | Pro |
| In Bloom | Walk | Flowers grow in front of the distance, petals drift | Distance, time | Pro |
| City Lights | Run | Windows light up with the kilometres, a tower passes in front | Distance, time | Pro |
| Open Road | Ride | The road comes at you over the handlebars | Distance, time | Pro |
| Tide Line | Walk | A wave washes in and leaves the stats in the sand | Distance, time | Pro |

- All drawn by run4share: no licences, no people (Francisco's rule for illustrations), no brand names.
- Heart rate, pace and calories appear only when the workout has them.
- The scenes are drawn by Flutter frame by frame, with the user's figures inside the scene, so no video files ship with
  the app. One scene is built first to check export speed on the Galaxy.
- The summit trail is a drawing, not the user's real route. Using their elevation profile as the mountain is a later idea.

## 31 · Surface

**Status, 8 Dec 2026:** built; Francisco approved it on his iPhone. The paint is black or white laid see-through instead of the
brown ink below: the same as multiply or screen with a grey, so no native blending is needed.

**Screen:** Surface.

- The sticker's existing Background handle opens **Surface**: Sticker / Painted / Light, with Tilt and Turn.
  Sticker keeps today's background slider.
- Painted is a multiply blend with a dark ink and a hint of blur, so texture and shadows show through. Light is
  the same idea for dark walls and roads.
- Works on videos and photos. On video the blend happens in the native export, so it has to be checked against the
  Flutter preview on both phones.
- `StickerPlacement` gains the two angles; drag, pinch and the handles must still follow the skewed sticker.

## 32 · Depth

**Status, 8 Dec 2026:** built; Francisco approved the cut-outs on his iPhone (the Galaxy is still to try). Differences from
the text: the cut-out is kept in memory, not as a file (finding it again takes a moment); without a route, Weave
passes the theme sticker through; Behind you is free, the rest Pro (question 1's recommendation).

**Screens:** Depth, Layer for one sticker, Touch up, Nobody found.

- New editor tool **Depth**, beside Theme, Stickers, Your data and Photo. It must fit a 360-wide phone.
  Only for photos until phase 33.
- **Only on the user's own picture (Francisco, 8 Dec 2026):** one picked from the phone, or one of their Strava
  photos. With a template's picture or a gradient background the Depth tool isn't shown.
  - Using a template with "Choose from my photos" counts as their own picture, so Depth is there.
  - Photo › Choose from my photos swaps the picture in the editor, and Depth then appears.
  - In code: photo IDs `photo:` and `strava:` have Depth; `template:` and `background:` don't.
  - The drawn scenes in the design stand in for the user's photo. No template ships with Depth on.
- **Flat / Behind you / Weave** set every sticker at once. Weave puts stickers behind and brings the lower
  half of the route in front, so it loops around the person.
- **Colour pop** is a switch that works with all three: the photo goes black and white, the subject stays
  in colour. With another photo effect selected, the subject stays untouched and the photo takes that effect.
- A selected sticker gets one new handle, **Layer**: In front / Through / Behind.
- **Touch up:** a brush that adds to or removes from the cut-out. The same brush is the way out when nothing
  is found.

**Build:**
- `SubjectSegmenter` interface (fake in tests), as already specified in `docs/ai_studio.md`.
  - Android: ML Kit Subject Segmentation. Still a beta, still images only; the model arrives through Google
    Play services, so the first use needs a connection.
  - iPhone: the Flutter plugin is Android only, so a small method channel to Apple Vision. iOS 17+ finds any
    subject. iOS 15–16 finds people only, so shoes need the brush there.
- The mask is cached as a file per photo and crop. Brush strokes are saved in the draft, so Edit again works.
- `CreationDraft` gains `depth` (colour pop, strokes) and each sticker gains `layer`. Old creations read as Flat.
- Watermark always stays in front.

**Trial first (before any UI):** 10 of Francisco's real photos on both phones: runner, shoes, group, cap and
hair, night, bike. Go on if most need no touch-up and a cut-out takes about 2 seconds or less.

**Relation to AI Studio:** this replaces its "Behind you" tab. Scene swap and Art style stay possible later
and reuse the same cut-out.

## 33 · Video depth

- **Behind you, on video:** trial on both phones with 5 clips. Needs a different Android model, because ML Kit
  Subject Segmentation doesn't do video. If edges flicker or export takes more than about 3 times the clip's
  length, it is left out.

**Later, not planned:** several clips in one video, maps and 3D flyovers.

## Every phase

Five languages, NEW tags, analytics events (what was used, never workout values), tests with fakes, and the
privacy policy updated: cut-outs and videos are processed on the phone.

## Questions for Francisco

| Q | Question | Recommendation |
|---|---|---|
| Q1 | What is free? (`ai_studio.md` made Behind you Pro) | **Behind you free**, with the watermark: every post advertises the app. Weave, Colour pop, per-sticker layers and Surface are Pro, previewed by everyone |
| Q2 | Is video free? | Own video with whole-workout figures free, with the watermark. Live stats, Motion and video depth are Pro |
| Q3 | Same one-off Pro price? | Yes for existing buyers. Consider a higher price for new buyers when video ships |
| Q4 | Longest clip? | 15 seconds at first |
| ~~Q5~~ | Photos or video first? | **Answered 8 Dec 2026: video first** |
| ~~Q7~~ | Depth on template pictures? | **Answered 8 Dec 2026: no, only on the user's own picture** |
| Q8 | Choose stats one by one on photos too? | Not now: videos only, see how people use it |
| Q9 | Which video templates are free? | **Decided (Francisco, 8 Dec 2026):** only Above the Clouds and Lift Off are free |
| Q10 | Anything to change in the seven scenes or their names? | |
| Q6 | Names: Depth, Weave, Surface, Motion? | Keep as working names |

## Sources

- [ML Kit Subject Segmentation](https://developers.google.com/ml-kit/vision/subject-segmentation/android)
- [google_mlkit_subject_segmentation](https://pub.dev/documentation/google_mlkit_subject_segmentation/latest/)
- [Apple: foreground mask, iOS 17](https://developer.apple.com/documentation/vision/vngenerateforegroundinstancemaskrequest)
- [Apple: person segmentation](https://developer.apple.com/documentation/vision/vngeneratepersonsegmentationrequest)
- [Media3 editing app guide](https://developer.android.com/media/implement/editing-app), [BitmapOverlay](https://developer.android.com/reference/androidx/media3/effect/BitmapOverlay)
- [RunCut](https://runcut.app/), [RunCut on the App Store](https://apps.apple.com/vn/app/runcut-run-ride-video-maker/id6775352847)
