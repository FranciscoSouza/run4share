# AI Studio (Pro): instructions for Claude Code

_16 Nov 2026 · written against commit `9798dea` · design approved by Francisco_

Read `CLAUDE.md` first; every rule there still holds. **Hard rule for this feature: everything runs on the phone.** No upload, no server, no paid API, no cost per image. The photo never leaves the device.

## Design files

| File | Shows |
|---|---|
| `design/AI Studio · 1 Behind you.png` | Big stat behind the athlete, presets Distance / Time / Pace / Sport |
| `design/AI Studio · 2 Scene swap.png` | Athlete cut out and placed on a scene: Mountains, Night city, Coast, Stadium |
| `design/AI Studio · 3 Art style.png` | Comic, Sketch, Watercolour |
| `design/AI Studio · 4 Working.png` | Progress while the person is being cut out |
| `design/AI Studio · 5 Without Pro.png` | Free user: locks on presets, "Unlock AI Studio with Pro" |

Interactive version (owner's account): https://claude.ai/artifact/XVgKQkZRFVboJ8JhQdvUfJ. The person in the mock-ups stands in for the user's own photo.

## The flow

1. **Entry point:** in the editor toolbar (`editor_screen.dart`, the `Row` of `_Tool`s, ~line 466) add a fifth tool, **AI** (Lucide `sparkles`, add it to `AppIcons`), with the Pro mark like the others.
   - Five tools must still fit on a 360-wide phone: shorten labels if needed and test it.
   - If they really don't fit, put a full-width "AI Studio" button at the top of the Photo panel instead, and tell Francisco.
2. **AI Studio** opens full screen (dark theme, `Theme(data: AppTheme.dark)`) on the current cropped photo, in the draft's format.
3. **Top bar:** Close (×), the title "AI Studio" with a sparkles icon, and **Apply**. Apply is disabled while working, and for free users it's replaced by a PRO badge.
4. **Preview:** the live result in the draft's format, about 270 px wide on a 390 phone, radius 16. It shows the theme sticker the way the editor will, so people see the final look.
5. **Tabs:** a segmented control with **Behind you · Scene · Art style**.
6. **Presets:** a horizontal row of 72×96 thumbnails with a label, and a 3 px ring in primary60 on the selected one. Each thumbnail is a small render of that preset on the user's own photo.
7. **Footer:** "Runs on your phone. Your photo never leaves it."
8. **Apply** returns to the editor with the result: the theme sticker, extras, colours and placements stay. **Close** changes nothing.
9. **Re-opening** AI Studio always starts from the original photo. Effects never stack. A "None" choice isn't needed: Close and Apply with the tab's first preset cover it. Instead, add **Remove AI** to the Photo panel when an AI edit is applied.
10. **Without Pro:** everything previews, with a lock on each preset. The bottom button **Unlock AI Studio with Pro** opens `AppRoutes.pro`, and after buying, the user comes back to AI Studio.

## The three tools

### 1. Behind you

A huge stat drawn **between the photo and the person**, so the person stands in front of the number (magazine-cover look).

- Presets: **Distance** (value, label "KILOMETRES" or "MILES"), **Time** (h:mm, "HOURS"; m:ss under an hour, "MINUTES"), **Pace** or **Speed** (as `Metric.rate` decides), **Sport** ("RUN", "RIDE"… with the weekday under it). Hide presets whose metric the activity lacks.
- Draw it in Barlow Condensed ExtraBold Italic: centred, top of the text at about 25 % of the canvas height, as wide as about 92 % of the canvas, with the small label above it. White by default; use `StickerStyle.colour` when the user picks one in the editor.
- Layer order in `StoryCanvas`: **photo → behind-you text → person cut-out → theme sticker → extras**. Add an optional `behind` widget and `foreground` image to `StoryCanvas` for this. The editor, the thumbnails and the export then all get it for free.

### 2. Scene swap

The person, cut out, placed on one of the app's own illustrations.

- Scenes are the template pictures already in the app: `summit-day` (Mountains), `final-score` (Night city), `coast-walk` (Coast), `race-day` (Stadium). Use the same `assets/templates/*.jpg` files; don't duplicate them.
- The person keeps their position and size from the cropped photo. The scene is cover-fitted to the format.
- The composite becomes the new background photo. Stickers go on top as normal.

### 3. Art style

The whole photo redrawn in a style, at full resolution (1080 px wide), using **GPU fragment shaders**. That means no model files, instant results and no download.

| Style | Recipe |
|---|---|
| Comic | colours posterised to 4–5 levels, black ink edges (Sobel, about 2–3 px at 1080), light halftone dots in the bright areas |
| Sketch | greyscale, dark pencil lines from edge detection (difference of Gaussians), paper colour `#F4F0E6`, light diagonal hatching in the shadows |
| Watercolour | Kuwahara filter (radius 5–6 at 1080), slightly washed-out colours, darker paint at edges, faint paper grain |

- Put the shaders in `shaders/` (declared under `flutter: shaders:` in `pubspec.yaml`) and run them with `FragmentProgram`.
- Render once into an offscreen `ui.Image` at export size, then cache it.
- Sketch makes the photo light, so the editor's automatic text colour should switch to black. It does that already through the background luminance check, if one exists; otherwise default the sticker to black for Sketch.

## Cutting out the person (Behind you and Scene)

- Put it behind an interface `SubjectSegmenter`, with `Future<SubjectMask?> segment(ui.Image photo)`, so tests use a fake.
- **Android:** `google_mlkit_subject_segmentation` (ML Kit, on-device; Google Play services may download the model once). Use the foreground confidence mask. Keep every subject, so a group photo keeps everyone.
- **iPhone:** first check whether the plugin version you add supports iOS. If it does, use it. If it doesn't, use Apple Vision `VNGenerateForegroundInstanceMaskRequest` through a small method channel.
  - That needs iOS 17. The app's deployment target is 15.0: on iOS 15–16, hide the Behind you and Scene tabs and keep Art style.
  - Don't raise the deployment target without asking Francisco.
- Work on the photo at export size (1080 px wide) and feather the mask edge by about 1.5 px.
- Cache the cut-out as a PNG in the app's support folder, keyed by photo id + crop + format, so re-opening the editor is instant.
- **No person found:** show "We couldn't find a person in this photo." on the Behind you and Scene tabs, and keep Art style working.
- **Working state:** dim the preview and show a progress ring with "Finding you in the photo…". Apply stays disabled until it's done.

## Saving and re-editing

- `CreationDraft` gets `final AiEdit? ai;`. `AiEdit` holds `tool` (behind, scene, art) and `preset` (a string id), and goes into the draft JSON next to `effect`.
- Results are always **regenerated from the original photo** when missing (they're deterministic), so My Creations › Edit works after the cache is cleared.
- An Art style and the Phase 17 photo effects (black-and-white, high contrast): apply the photo effect after the AI edit, so both can be combined.
- Export (`share_screen.dart`) renders through the same `StoryCanvas`, so the exported image matches the editor exactly.

## Pro

AI Studio is Pro (`isProProvider`). Free users can open it and preview everything, but Apply sends them to Pro. Add a line to the Pro screen's benefits: "AI Studio: stats behind you, scene swap and art styles".

## Texts (all five languages)

| Key | en | pt (BR) |
|---|---|---|
| `aiStudio` | AI Studio | AI Studio |
| `aiTool` | AI | IA |
| `aiApply` | Apply | Aplicar |
| `aiTabBehind` | Behind you | Atrás de você |
| `aiTabScene` | Scene | Cenário |
| `aiTabArt` | Art style | Estilo artístico |
| `aiPresetDistance` / `Time` / `Pace` / `Speed` / `Sport` | Distance / Time / Pace / Speed / Sport | Distância / Tempo / Ritmo / Velocidade / Esporte |
| `aiSceneMountains` / `NightCity` / `Coast` / `Stadium` | Mountains / Night city / Coast / Stadium | Montanhas / Cidade à noite / Litoral / Estádio |
| `aiArtComic` / `Sketch` / `Watercolour` | Comic / Sketch / Watercolour | Quadrinhos / Esboço / Aquarela |
| `aiWorking` | Finding you in the photo… | Encontrando você na foto… |
| `aiNoPerson` | We couldn't find a person in this photo. | Não encontramos uma pessoa nesta foto. |
| `aiOnDevice` | Runs on your phone. Your photo never leaves it. | Roda no seu celular. Sua foto não sai dele. |
| `aiUnlock` | Unlock AI Studio with Pro | Desbloqueie o AI Studio com o Pro |
| `aiRemove` | Remove AI | Remover IA |
| `proBenefitAi` | AI Studio: stats behind you, scene swap and art styles | AI Studio: números atrás de você, troca de cenário e estilos artísticos |

Big-stat labels ("KILOMETRES", "HOURS"…) also need keys in all languages. Then run `python3 tool/translations.py export`.

## Privacy

Update `docs/privacy-policy.md`: AI Studio processes photos only on the device; on Android, Google Play services may download the ML Kit model once; no photo is sent anywhere.

## Tests

| Test | Checks |
|---|---|
| `test/ai/ai_edit_test.dart` | `AiEdit` JSON round trip; old drafts without `ai` still load |
| `test/ai/ai_studio_screen_test.dart` | tabs switch presets; the working state disables Apply; fake segmenter with no subject → message, and Art style still works; free user → locks, and Unlock opens Pro; Pro user → Apply returns the edit to the editor; Close changes nothing |
| `test/editor/story_canvas_layers_test.dart` | layer order photo → behind text → cut-out → theme sticker → extras |
| `test/ai/behind_presets_test.dart` | presets hidden when the metric is missing; km/mi and pace/speed labels |
| art styles | shaders can't run in widget tests: put them behind an `ArtStyler` interface with a fake, and test that the selection and caching logic call it once per photo + style |

## Check-points on Francisco's phone (Galaxy S22)

1. Behind you on a real running photo: the number sits behind the person, with clean edges (hair and arms), in under about 2 s.
2. A group photo: everyone stays in front.
3. Scene swap on each of the 4 scenes looks believable enough, with stickers readable.
4. Comic, Sketch and Watercolour at full resolution: the export looks as sharp as the preview.
5. Airplane mode: everything still works (proof that nothing goes online).
6. A free user (Laboratory › Pretend Pro off): previews work, Apply goes to Pro.
7. Edit again from My Creations: the AI edit comes back.

When done, add a **Phase 19 status (AI Studio)** block to `CLAUDE.md`. Later idea, not now: camera angles (aerial, top-down, low angle…), which need generative AI and can't be free on-device today.
