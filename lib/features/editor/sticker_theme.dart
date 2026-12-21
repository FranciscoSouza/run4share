import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart'
    show SportKind;
import 'package:run4share/features/create/creation_draft.dart';

/// What a sticker can show. [rate] is pace on foot and speed on wheels;
/// [effort] is Strava's Relative Effort.
enum Metric {
  distance,
  time,
  rate,
  heartRate,
  calories,
  elevation,
  effort,

  /// From the recording, on the user's own videos only: no theme has them.
  maxHeartRate,
  bestRate,
}

/// How a sticker arranges its metrics. Each layout is drawn by
/// `StickerView`; new themes reuse layouts with other metrics or styles.
enum StickerLayout {
  /// Metrics side by side: label above value.
  inline,

  /// Metrics one below the other, left-aligned.
  stack,

  /// One huge value with "RUN · THURSDAY" under it.
  hero,

  /// Each metric in a coloured box.
  poster,

  /// One value inside a ring.
  ring,

  /// One small value above a huge weekday.
  weekday,

  /// A race-number card: name on top, the first metric as the number,
  /// the others underneath, pin holes in the corners.
  bib,

  /// A till receipt: name and date, the other metrics as line items, the
  /// first as the total, a barcode at the bottom.
  receipt,

  /// A stadium board: each metric lit in its own dark box.
  scoreboard,

  /// Outlined capsules that wrap: date, sport icon, then each metric.
  pills,

  /// A title over rows "Distance ······ 10.02 km" with dotted leaders.
  logbook,

  /// An outlined tag with a torn bottom edge: sport icon, the weekday
  /// large, the date small.
  ticket,
}

/// One theme = one whole sticker: layout plus the metrics it shows. The
/// metric list is authoritative: a theme is only offered when the activity
/// has every metric it needs.
@immutable
class StickerTheme {
  const StickerTheme({
    required this.id,
    required this.name,
    required this.layout,
    required this.metrics,
    required this.position,
    this.optional = const [],
    this.colour = StickerColour.white,
    this.pro = false,
  });

  final String id;

  /// Shown under the thumbnail; a product name, not translated.
  final String name;
  final StickerLayout layout;
  final List<Metric> metrics;

  /// Shown after [metrics] when the activity has them; never required.
  final List<Metric> optional;

  /// Where the sticker's centre starts, as fractions of the canvas.
  final Offset position;

  /// The theme's own colour, used until the user picks another.
  final StickerColour colour;

  /// Pro only. The seven launch themes are free; themes added later can
  /// be Pro (decided 15 Nov 2026).
  final bool pro;
}

/// The catalogue, in carousel order.
const stickerThemes = <StickerTheme>[
  StickerTheme(
    id: 'inline-top',
    name: 'Inline Top',
    layout: StickerLayout.inline,
    metrics: [Metric.distance, Metric.time, Metric.rate],
    position: Offset(0.5, 0.72),
  ),
  StickerTheme(
    id: 'vertical-stack',
    name: 'Vertical Stack',
    layout: StickerLayout.stack,
    metrics: [Metric.distance, Metric.time, Metric.rate],
    position: Offset(0.32, 0.36),
  ),
  StickerTheme(
    id: 'big-distance',
    name: 'Big Distance',
    layout: StickerLayout.hero,
    metrics: [Metric.distance],
    position: Offset(0.5, 0.2),
  ),
  // Dec 2026: Big Distance's layout for the duration, so workouts
  // without distance (gym, yoga) have a hero sticker. Free.
  StickerTheme(
    id: 'big-time',
    name: 'Big Time',
    layout: StickerLayout.hero,
    metrics: [Metric.time],
    position: Offset(0.5, 0.2),
  ),
  StickerTheme(
    id: 'poster',
    name: 'Poster',
    layout: StickerLayout.poster,
    metrics: [Metric.distance, Metric.time, Metric.rate],
    position: Offset(0.62, 0.5),
    colour: StickerColour.amber,
  ),
  StickerTheme(
    id: 'heart-ring',
    name: 'Heart Ring',
    layout: StickerLayout.ring,
    metrics: [Metric.heartRate],
    position: Offset(0.5, 0.42),
  ),
  StickerTheme(
    id: 'weekday',
    name: 'Weekday',
    layout: StickerLayout.weekday,
    metrics: [Metric.distance],
    position: Offset(0.5, 0.62),
  ),
  StickerTheme(
    id: 'time-calories',
    name: 'Time & Calories',
    layout: StickerLayout.inline,
    metrics: [Metric.time, Metric.calories],
    position: Offset(0.5, 0.72),
  ),
  // Phase 12: the first Pro themes.
  StickerTheme(
    id: 'race-bib',
    name: 'Race Bib',
    layout: StickerLayout.bib,
    metrics: [Metric.distance, Metric.time, Metric.rate],
    position: Offset(0.5, 0.7),
    pro: true,
  ),
  StickerTheme(
    id: 'receipt',
    name: 'Receipt',
    layout: StickerLayout.receipt,
    metrics: [Metric.distance, Metric.time, Metric.rate],
    position: Offset(0.5, 0.6),
    pro: true,
  ),
  StickerTheme(
    id: 'scoreboard',
    name: 'Scoreboard',
    layout: StickerLayout.scoreboard,
    metrics: [Metric.distance, Metric.time, Metric.rate],
    position: Offset(0.5, 0.76),
    colour: StickerColour.amber,
    pro: true,
  ),
  // Phase 24 (v2): Pills is free, Logbook and Day Ticket are Pro.
  StickerTheme(
    id: 'pills',
    name: 'Pills',
    layout: StickerLayout.pills,
    metrics: [Metric.distance, Metric.time],
    optional: [Metric.rate, Metric.calories, Metric.heartRate, Metric.effort],
    position: Offset(0.5, 0.78),
  ),
  StickerTheme(
    id: 'logbook',
    name: 'Logbook',
    layout: StickerLayout.logbook,
    metrics: [Metric.distance, Metric.rate, Metric.time],
    optional: [
      Metric.calories,
      Metric.heartRate,
      Metric.elevation,
      Metric.effort,
    ],
    position: Offset(0.5, 0.66),
    pro: true,
  ),
  StickerTheme(
    id: 'day-ticket',
    name: 'Day Ticket',
    layout: StickerLayout.ticket,
    metrics: [],
    // The duration joins the date line when known (Dec 2026).
    optional: [Metric.time],
    position: Offset(0.5, 0.3),
    pro: true,
  ),
];

StickerTheme? themeById(String? id) {
  for (final theme in stickerThemes) {
    if (theme.id == id) return theme;
  }
  return null;
}

/// An extra sticker a template places with its theme.
@immutable
class TemplateExtra {
  const TemplateExtra({
    required this.kind,
    required this.center,
    this.value = '',
    this.scale = 1,
    this.rotation = 0,
  });

  final ExtraKind kind;

  /// As in `ExtraSticker.value` (a route style, a label...).
  final String value;

  /// Fractions of the canvas.
  final Offset center;
  final double scale;

  /// Radians, clockwise.
  final double rotation;
}

/// Pictures under assets/templates/ that exist (see the README there):
/// the app's own illustrations since phase 18. A template not listed
/// keeps its gradient.
const templatePhotos = <String>{
  'sunrise-half',
  'summit-day',
  'mountain-climb',
  'final-score',
  'race-day',
  'run-receipt',
  'coast-walk',
  'story-hero',
  'top-line',
  'left-stack',
  'race-poster',
  'gym-hour',
  'studio-flow',
  'solo-sunrise',
  'indoor-trainer',
  'home-spin',
  'cafe-stop',
  'mtb-trail',
  'speed-lane',
  'finish-line',
  'autumn-trail',
  'snowy-pass',
  'coastal-cliffs',
  'jungle-trek',
  'desert-canyon',
  'base-camp',
  'trail-race',
  'spring-lake',
  'garden-stroll',
  'city-walk',
  'treadmill-walk',
  'sunset-beach',
  'crossfit-wod',
  'kettlebell',
  'hyrox',
  'iron-gym',
  'cardio-room',
  'good-dog',
  'cat-nap',
  'hidden-lion',
  'muddy-paws',
  'race-kit',
  'gel-wall',
  'heavy-metal',
  'reformer-light',
  'mat-and-ring',
  'the-hundred',
  'prop-wall',
};

/// The asset path of a picture in [templatePhotos].
String templatePicturePath(String picture) => 'assets/templates/$picture.jpg';

/// A Popular template: a theme in a format, with sample art, for one sport,
/// optionally with extra stickers (charts, route, labels).
@immutable
class StoryTemplate {
  const StoryTemplate({
    required this.id,
    required this.name,
    required this.themeId,
    required this.format,
    required this.colours,
    this.sport = SportKind.run,
    this.extras = const [],
    this.featured = false,
    this.proOnly = false,
    this.position,
    this.style = const StickerStyle(),
    this.morePictures = const [],
  });

  final String id;
  final String name;
  final String themeId;
  final ShareFormat format;

  /// Gradient standing in for a photo until there is one.
  final List<Color> colours;

  /// The sport the sample data and photo show.
  final SportKind sport;

  /// Extra stickers placed with the theme.
  final List<TemplateExtra> extras;

  /// Shown in the Home carousel (others only in See all).
  final bool featured;

  /// Pro even though its theme is free (Francisco, 16 Nov 2026: Summit
  /// Day and Mountain Climb; Sunrise Half and Coast Walk stay free, their
  /// extras then need Pro only to export).
  final bool proOnly;

  StickerTheme get theme => themeById(themeId)!;

  /// Where this template puts the theme sticker, to suit its picture;
  /// null uses the theme's own position (Francisco, 16 Nov 2026).
  final Offset? position;

  /// Colour and backing for the theme sticker, carried into the editor
  /// when the template is used (a soft backing where the sky is pale).
  final StickerStyle style;

  /// The theme sticker's centre: the template's, else the theme's.
  Offset get stickerCenter => position ?? theme.position;

  /// Pro when its theme is, or when marked so.
  bool get pro => theme.pro || proOnly;

  /// `assets/templates/<id>.jpg` when present; null → gradient [colours].
  String? get photo =>
      templatePhotos.contains(id) ? templatePicturePath(id) : null;

  /// Other pictures from the set offered with this one (Dec 2026: users
  /// expected to post the template's own picture, so the preview offers
  /// a few, plus "Your photo").
  final List<String> morePictures;

  /// Pictures to choose from in the preview, its own first; names in
  /// [templatePhotos].
  List<String> get pictures => [
        if (photo != null) id,
        for (final p in morePictures)
          if (templatePhotos.contains(p)) p,
      ];
}

/// The catalogue: the ten featured ones in carousel order (Gym Hour and
/// Studio Flow, for workouts without distance, Dec 2026), pets and gear,
/// then the four free ones (docs/home_templates.md). Positions suit each picture
/// (docs/illustrations.md): stickers on sky or plain ground, clear of
/// busy middles and banners.
const storyTemplates = <StoryTemplate>[
  StoryTemplate(
    id: 'sunrise-half',
    name: 'Sunrise Half',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['run-receipt', 'story-hero'],
    colours: [Color(0xFFF0A65A), Color(0xFFB8653A), Color(0xFF6E3B2A)],
    featured: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.pace,
        center: Offset(0.5, 0.86),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'gym-hour',
    name: 'Gym Hour',
    themeId: 'big-time',
    format: ShareFormat.story,
    morePictures: ['studio-flow'],
    colours: [Color(0xFF3E3C42), Color(0xFFF0A466), Color(0xFF8A6A55)],
    sport: SportKind.workout,
    featured: true,
    position: Offset(0.5, 0.11),
    extras: [
      TemplateExtra(
        kind: ExtraKind.food,
        value: 'burger',
        center: Offset(0.5, 0.86),
      ),
    ],
  ),
  StoryTemplate(
    id: 'good-dog',
    name: 'Good Dog',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['muddy-paws', 'garden-stroll'],
    colours: [Color(0xFF5FACDB), Color(0xFF7DB36B), Color(0xFF3F7A4A)],
    sport: SportKind.walk,
    position: Offset(0.5, 0.19),
    // Free (Francisco, 10 Dec 2026).
    featured: true,
  ),
  StoryTemplate(
    id: 'summit-day',
    name: 'Summit Day',
    themeId: 'vertical-stack',
    format: ShareFormat.story,
    morePictures: ['story-hero', 'mountain-climb'],
    colours: [Color(0xFFC9DCE6), Color(0xFF7A9A86), Color(0xFF3E5A48)],
    sport: SportKind.hike,
    featured: true,
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.elevation,
        center: Offset(0.5, 0.84),
        scale: 0.95,
      ),
    ],
  ),
  StoryTemplate(
    id: 'mountain-climb',
    name: 'Mountain Climb',
    themeId: 'inline-top',
    format: ShareFormat.story,
    morePictures: ['top-line', 'summit-day'],
    colours: [Color(0xFF8CC2E8), Color(0xFF5A7A8C), Color(0xFF3F7A66)],
    position: Offset(0.5, 0.07),
    sport: SportKind.ride,
    featured: true,
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.route,
        value: 'glow',
        center: Offset(0.5, 0.48),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'studio-flow',
    name: 'Studio Flow',
    themeId: 'day-ticket',
    format: ShareFormat.story,
    morePictures: ['gym-hour'],
    colours: [Color(0xFF6F8C7A), Color(0xFFF4DDBC), Color(0xFFC9AE8C)],
    sport: SportKind.workout,
    featured: true,
    position: Offset(0.5, 0.14),
    extras: [
      TemplateExtra(
        kind: ExtraKind.heartRate,
        center: Offset(0.5, 0.88),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'final-score',
    name: 'Night Run',
    themeId: 'scoreboard',
    format: ShareFormat.story,
    morePictures: ['race-poster', 'left-stack'],
    colours: [Color(0xFF1F2A44), Color(0xFF2B3560), Color(0xFF0E1220)],
    position: Offset(0.5, 0.86),
    featured: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.heartRate,
        // Below the corner where the PRO badge sits.
        center: Offset(0.5, 0.2),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'race-day',
    name: 'Race Day',
    themeId: 'race-bib',
    format: ShareFormat.story,
    morePictures: ['sunrise-half', 'left-stack'],
    colours: [Color(0xFF5FACDB), Color(0xFF7FB3C8), Color(0xFFC0533A)],
    featured: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.label,
        value: 'record',
        center: Offset(0.74, 0.56),
        scale: 1.2,
        rotation: 0.1,
      ),
    ],
  ),
  StoryTemplate(
    id: 'run-receipt',
    name: 'Run Receipt',
    themeId: 'receipt',
    format: ShareFormat.story,
    morePictures: ['sunrise-half', 'coast-walk'],
    colours: [Color(0xFFF0A65A), Color(0xFFB8653A), Color(0xFF6E3B2A)],
    featured: true,
  ),
  StoryTemplate(
    id: 'coast-walk',
    name: 'Coast Walk',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['story-hero', 'left-stack'],
    colours: [Color(0xFFBFD8E6), Color(0xFF2E92CE), Color(0xFFC9B48A)],
    sport: SportKind.walk,
    featured: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.route,
        value: 'glow',
        center: Offset(0.5, 0.56),
        scale: 0.9,
      ),
    ],
  ),
  // Pets and gear (10 Dec 2026).
  StoryTemplate(
    id: 'cat-nap',
    name: 'Cat Nap',
    themeId: 'day-ticket',
    format: ShareFormat.story,
    morePictures: ['good-dog', 'run-receipt'],
    colours: [Color(0xFFF4DDBC), Color(0xFFF2B97A), Color(0xFF8A6A55)],
    position: Offset(0.5, 0.16),
  ),
  StoryTemplate(
    id: 'hidden-lion',
    name: 'Hidden Lion',
    themeId: 'inline-top',
    format: ShareFormat.story,
    morePictures: ['desert-canyon', 'autumn-trail'],
    colours: [Color(0xFFF6B04C), Color(0xFFE07A3A), Color(0xFF8A4A22)],
    sport: SportKind.hike,
    position: Offset(0.5, 0.13),
    proOnly: true,
  ),
  StoryTemplate(
    id: 'muddy-paws',
    name: 'Muddy Paws',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['good-dog', 'garden-stroll'],
    colours: [Color(0xFFC9A27A), Color(0xFFA87B52), Color(0xFF6E4A2A)],
    sport: SportKind.walk,
    position: Offset(0.5, 0.15),
    style: StickerStyle(background: 0.3),
    proOnly: true,
  ),
  StoryTemplate(
    id: 'race-kit',
    name: 'Race Kit',
    themeId: 'race-bib',
    format: ShareFormat.story,
    morePictures: ['race-day', 'sunrise-half'],
    colours: [Color(0xFF5FACDB), Color(0xFF2F7FC6), Color(0xFF1D4E89)],
    position: Offset(0.5, 0.25),
  ),
  StoryTemplate(
    id: 'gel-wall',
    name: 'Gel Wall',
    themeId: 'scoreboard',
    format: ShareFormat.story,
    morePictures: ['finish-line', 'speed-lane'],
    colours: [Color(0xFFFF6B4A), Color(0xFFFFC93C), Color(0xFF2FB7AA)],
    sport: SportKind.ride,
    position: Offset(0.5, 0.5),
  ),
  StoryTemplate(
    id: 'heavy-metal',
    name: 'Heavy Metal',
    themeId: 'big-time',
    format: ShareFormat.story,
    morePictures: ['iron-gym', 'gym-hour'],
    colours: [Color(0xFF3B3533), Color(0xFF4A2C7A), Color(0xFF14161C)],
    sport: SportKind.workout,
    position: Offset(0.5, 0.17),
    proOnly: true,
  ),
  StoryTemplate(
    id: 'story-hero',
    name: 'Story Hero',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['sunrise-half', 'coast-walk'],
    colours: [Color(0xFF4A9AD8), Color(0xFF8CC4EC), Color(0xFF3F7A6A)],
    // Pale sky: a soft dark backing keeps the white text readable.
    style: StickerStyle(background: 0.3),
  ),
  StoryTemplate(
    id: 'top-line',
    name: 'Top Line',
    themeId: 'inline-top',
    format: ShareFormat.story,
    morePictures: ['mountain-climb', 'sunrise-half'],
    colours: [Color(0xFF6A3F9A), Color(0xFF2A1F45), Color(0xFF1A1426)],
    // Pale sky: a soft dark backing keeps the white text readable.
    style: StickerStyle(background: 0.3),
    position: Offset(0.5, 0.07),
    sport: SportKind.ride,
  ),
  StoryTemplate(
    id: 'left-stack',
    name: 'Left Stack',
    themeId: 'vertical-stack',
    format: ShareFormat.story,
    morePictures: ['final-score', 'race-poster'],
    colours: [Color(0xFF1E3F6E), Color(0xFF27406B), Color(0xFFB8492F)],
    position: Offset(0.3, 0.52),
  ),
  StoryTemplate(
    id: 'race-poster',
    name: 'Race Poster',
    themeId: 'poster',
    format: ShareFormat.story,
    morePictures: ['final-score', 'left-stack'],
    colours: [Color(0xFF6B4E7A), Color(0xFFC07A5A), Color(0xFF2A2235)],
    position: Offset(0.6, 0.82),
    // The fourth Run template: Pro, so each sport keeps three free
    // (Francisco, 4 Dec 2026).
    proOnly: true,
  ),
  // Dec 2026: more per sport (Francisco approved the canvas, 4 Dec
  // 2026). See all only; three free templates per sport, the rest Pro.
  StoryTemplate(
    id: 'solo-sunrise',
    name: 'Solo Sunrise',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['finish-line', 'speed-lane'],
    colours: [Color(0xFFF6C27A), Color(0xFFB9794E), Color(0xFF56703E)],
    sport: SportKind.ride,
    position: Offset(0.5, 0.14),
  ),
  StoryTemplate(
    id: 'indoor-trainer',
    name: 'Pain Cave',
    themeId: 'inline-top',
    format: ShareFormat.story,
    morePictures: ['home-spin', 'speed-lane'],
    colours: [Color(0xFF22343F), Color(0xFFE9915E), Color(0xFF6E5A4A)],
    sport: SportKind.ride,
    position: Offset(0.5, 0.07),
  ),
  StoryTemplate(
    id: 'home-spin',
    name: 'Home Spin',
    themeId: 'pills',
    format: ShareFormat.story,
    morePictures: ['indoor-trainer', 'cafe-stop'],
    colours: [Color(0xFFE8D6C2), Color(0xFF7E8F6E), Color(0xFFB48E6A)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.ride,
    position: Offset(0.5, 0.12),
    proOnly: true,
  ),
  StoryTemplate(
    id: 'cafe-stop',
    name: 'Café Stop',
    themeId: 'receipt',
    format: ShareFormat.story,
    morePictures: ['solo-sunrise', 'home-spin'],
    colours: [Color(0xFFBFDCEB), Color(0xFFD9C4A8), Color(0xFF9A9A96)],
    sport: SportKind.ride,
    position: Offset(0.5, 0.62),
  ),
  StoryTemplate(
    id: 'mtb-trail',
    name: 'Singletrack',
    themeId: 'vertical-stack',
    format: ShareFormat.story,
    morePictures: ['mountain-climb', 'solo-sunrise'],
    colours: [Color(0xFFCFE3E0), Color(0xFF6B8F5E), Color(0xFFA97B52)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.ride,
    position: Offset(0.3, 0.2),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.elevation,
        center: Offset(0.5, 0.86),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'speed-lane',
    name: 'Speed Lane',
    themeId: 'scoreboard',
    format: ShareFormat.story,
    morePictures: ['solo-sunrise', 'finish-line'],
    colours: [Color(0xFF3B2E5A), Color(0xFFC76E5E), Color(0xFF2A2330)],
    sport: SportKind.ride,
    position: Offset(0.5, 0.14),
  ),
  StoryTemplate(
    id: 'finish-line',
    name: 'Finish Line',
    themeId: 'race-bib',
    format: ShareFormat.story,
    morePictures: ['speed-lane', 'cafe-stop'],
    colours: [Color(0xFF9ACBEA), Color(0xFF4A4A52), Color(0xFFC0533A)],
    sport: SportKind.ride,
    position: Offset(0.5, 0.52),
    extras: [
      TemplateExtra(
        kind: ExtraKind.label,
        value: 'record',
        center: Offset(0.74, 0.38),
        scale: 1.2,
        rotation: 0.1,
      ),
    ],
  ),
  StoryTemplate(
    id: 'autumn-trail',
    name: 'Autumn Trail',
    themeId: 'vertical-stack',
    format: ShareFormat.story,
    morePictures: ['spring-lake', 'desert-canyon'],
    colours: [Color(0xFFF3D8B0), Color(0xFFC0533A), Color(0xFFB9843F)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.hike,
    position: Offset(0.3, 0.2),
  ),
  StoryTemplate(
    id: 'snowy-pass',
    name: 'Snowy Pass',
    themeId: 'big-distance',
    format: ShareFormat.story,
    morePictures: ['base-camp', 'summit-day'],
    colours: [Color(0xFF9FB8CF), Color(0xFFE9EEF3), Color(0xFF3E5A55)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.hike,
    position: Offset(0.5, 0.5),
  ),
  StoryTemplate(
    id: 'coastal-cliffs',
    name: 'Coastal Cliffs',
    themeId: 'inline-top',
    format: ShareFormat.story,
    morePictures: ['spring-lake', 'autumn-trail'],
    colours: [Color(0xFF9DD0EE), Color(0xFF2E86BF), Color(0xFF6E9A5A)],
    sport: SportKind.hike,
    position: Offset(0.5, 0.8),
  ),
  StoryTemplate(
    id: 'jungle-trek',
    name: 'Jungle Trek',
    themeId: 'pills',
    format: ShareFormat.story,
    morePictures: ['autumn-trail', 'desert-canyon'],
    colours: [Color(0xFF3F6E4E), Color(0xFFBFE6EE), Color(0xFF1F4A33)],
    sport: SportKind.hike,
    position: Offset(0.5, 0.78),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.route,
        value: 'glow',
        center: Offset(0.5, 0.42),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'desert-canyon',
    name: 'Desert Canyon',
    themeId: 'logbook',
    format: ShareFormat.story,
    morePictures: ['trail-race', 'autumn-trail'],
    colours: [Color(0xFF7FC2E8), Color(0xFFB5532E), Color(0xFFD98A54)],
    sport: SportKind.hike,
    position: Offset(0.5, 0.18),
  ),
  StoryTemplate(
    id: 'base-camp',
    name: 'Base Camp',
    themeId: 'vertical-stack',
    format: ShareFormat.story,
    morePictures: ['snowy-pass', 'summit-day'],
    colours: [Color(0xFF2D4C7A), Color(0xFFE6ECF4), Color(0xFFA8A29A)],
    sport: SportKind.hike,
    position: Offset(0.3, 0.2),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.elevation,
        center: Offset(0.5, 0.86),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'trail-race',
    name: 'Trail Race',
    themeId: 'race-bib',
    format: ShareFormat.story,
    morePictures: ['desert-canyon', 'snowy-pass'],
    colours: [Color(0xFFBFE0E8), Color(0xFF7FA36A), Color(0xFFE0532A)],
    sport: SportKind.hike,
    position: Offset(0.5, 0.2),
  ),
  StoryTemplate(
    id: 'spring-lake',
    name: 'Spring Lake',
    themeId: 'day-ticket',
    format: ShareFormat.story,
    morePictures: ['autumn-trail', 'coastal-cliffs'],
    colours: [Color(0xFFCDE6F2), Color(0xFF6FB1D6), Color(0xFF8CC27A)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.hike,
    position: Offset(0.5, 0.14),
  ),
  StoryTemplate(
    id: 'garden-stroll',
    name: 'Garden Stroll',
    themeId: 'pills',
    format: ShareFormat.story,
    morePictures: ['city-walk', 'sunset-beach'],
    colours: [Color(0xFFD6ECF2), Color(0xFF7FB46A), Color(0xFFE6D2A8)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.walk,
    position: Offset(0.5, 0.12),
  ),
  StoryTemplate(
    id: 'city-walk',
    name: 'City Walk',
    themeId: 'inline-top',
    format: ShareFormat.story,
    morePictures: ['garden-stroll', 'treadmill-walk'],
    colours: [Color(0xFFF2D9C2), Color(0xFF8C5E5A), Color(0xFF8E8A86)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.walk,
    position: Offset(0.5, 0.07),
  ),
  StoryTemplate(
    id: 'treadmill-walk',
    name: 'Treadmill Walk',
    themeId: 'poster',
    format: ShareFormat.story,
    morePictures: ['city-walk', 'cardio-room'],
    colours: [Color(0xFF3A3F48), Color(0xFF9CC7E2), Color(0xFF55525A)],
    sport: SportKind.walk,
    position: Offset(0.5, 0.72),
    proOnly: true,
  ),
  StoryTemplate(
    id: 'sunset-beach',
    name: 'Sunset Beach',
    themeId: 'weekday',
    format: ShareFormat.story,
    morePictures: ['coast-walk', 'garden-stroll'],
    colours: [Color(0xFF5A3E7A), Color(0xFFE07A6A), Color(0xFFE8C49A)],
    sport: SportKind.walk,
    position: Offset(0.5, 0.16),
    proOnly: true,
  ),
  StoryTemplate(
    id: 'crossfit-wod',
    name: 'WOD',
    themeId: 'big-time',
    format: ShareFormat.story,
    morePictures: ['iron-gym', 'kettlebell'],
    colours: [Color(0xFF2B2B30), Color(0xFFC0533A), Color(0xFF4A4A50)],
    sport: SportKind.workout,
    position: Offset(0.5, 0.5),
  ),
  StoryTemplate(
    id: 'kettlebell',
    name: 'Kettlebell',
    themeId: 'time-calories',
    format: ShareFormat.story,
    morePictures: ['gym-hour', 'crossfit-wod'],
    colours: [Color(0xFF8C8A86), Color(0xFFF3D9A6), Color(0xFF5E5A55)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.workout,
    position: Offset(0.5, 0.13),
  ),
  StoryTemplate(
    id: 'hyrox',
    name: 'Station Race',
    themeId: 'heart-ring',
    format: ShareFormat.story,
    morePictures: ['crossfit-wod', 'cardio-room'],
    colours: [Color(0xFF141821), Color(0xFFF2D32E), Color(0xFF2A3A5A)],
    sport: SportKind.workout,
    position: Offset(0.5, 0.36),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.heartRate,
        center: Offset(0.5, 0.88),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'iron-gym',
    name: 'Iron Gym',
    themeId: 'big-time',
    format: ShareFormat.story,
    morePictures: ['crossfit-wod', 'gym-hour'],
    colours: [Color(0xFF3B3533), Color(0xFFC0533A), Color(0xFF2A2624)],
    sport: SportKind.workout,
    position: Offset(0.5, 0.82),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.food,
        value: 'pizza',
        center: Offset(0.5, 0.14),
      ),
    ],
  ),
  StoryTemplate(
    id: 'cardio-room',
    name: 'Cardio Room',
    themeId: 'time-calories',
    format: ShareFormat.story,
    morePictures: ['kettlebell', 'studio-flow'],
    colours: [Color(0xFFE6EEF2), Color(0xFFF2B97A), Color(0xFF8A9AA6)],
    // Pale background: a soft dark backing.
    style: StickerStyle(background: 0.3),
    sport: SportKind.workout,
    position: Offset(0.5, 0.13),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.heartRate,
        center: Offset(0.5, 0.88),
        scale: 0.9,
      ),
    ],
  ),
  // Pilates (Francisco, 21 Dec 2026): Reformer Light and Mat & Ring are
  // free, The Hundred and Prop Wall Pro. Pale pictures take dark text.
  StoryTemplate(
    id: 'reformer-light',
    name: 'Reformer Light',
    themeId: 'big-time',
    format: ShareFormat.story,
    morePictures: ['mat-and-ring', 'prop-wall'],
    colours: [Color(0xFFF1E4D3), Color(0xFFE6B6A2), Color(0xFFD8B48A)],
    sport: SportKind.pilates,
    position: Offset(0.5, 0.14),
    style: StickerStyle(colour: StickerColour.black),
    extras: [
      TemplateExtra(
        kind: ExtraKind.food,
        value: 'banana',
        center: Offset(0.5, 0.88),
      ),
    ],
  ),
  StoryTemplate(
    id: 'mat-and-ring',
    name: 'Mat & Ring',
    themeId: 'time-calories',
    format: ShareFormat.story,
    morePictures: ['reformer-light', 'the-hundred'],
    colours: [Color(0xFFE7CFAD), Color(0xFF7FA392), Color(0xFF3E4F63)],
    sport: SportKind.pilates,
    position: Offset(0.5, 0.12),
    style: StickerStyle(colour: StickerColour.black),
  ),
  StoryTemplate(
    id: 'the-hundred',
    name: 'The Hundred',
    themeId: 'big-time',
    format: ShareFormat.story,
    morePictures: ['reformer-light', 'mat-and-ring'],
    colours: [Color(0xFFC4643F), Color(0xFF9C4630), Color(0xFFFCEBD8)],
    sport: SportKind.pilates,
    position: Offset(0.5, 0.47),
    proOnly: true,
    extras: [
      TemplateExtra(
        kind: ExtraKind.heartRate,
        center: Offset(0.5, 0.87),
        scale: 0.9,
      ),
    ],
  ),
  StoryTemplate(
    id: 'prop-wall',
    name: 'Prop Wall',
    themeId: 'day-ticket',
    format: ShareFormat.story,
    morePictures: ['reformer-light', 'mat-and-ring'],
    colours: [Color(0xFFF4EBDF), Color(0xFFB98A5E), Color(0xFFC9A47D)],
    sport: SportKind.pilates,
    position: Offset(0.5, 0.16),
    style: StickerStyle(colour: StickerColour.black),
    extras: [
      TemplateExtra(
        kind: ExtraKind.food,
        value: 'latte',
        center: Offset(0.5, 0.88),
      ),
    ],
  ),
];

/// The Home carousel's templates, in order.
final List<StoryTemplate> featuredTemplates = [
  for (final t in storyTemplates)
    if (t.featured) t,
];

StoryTemplate? templateById(String? id) {
  for (final template in storyTemplates) {
    if (template.id == id) return template;
  }
  return null;
}
