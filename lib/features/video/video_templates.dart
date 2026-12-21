import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/scenes.dart';
import 'package:run4share/features/video/scenes_gear.dart';
import 'package:run4share/features/video/scenes_hike.dart';
import 'package:run4share/features/video/scenes_pets.dart';
import 'package:run4share/features/video/scenes_pilates.dart';
import 'package:run4share/features/video/scenes_ride.dart';
import 'package:run4share/features/video/scenes_run.dart';
import 'package:run4share/features/video/scenes_walk.dart';
import 'package:run4share/features/video/scenes_workout.dart';

/// Every video template lasts this long.
const Duration videoTemplateLength = draftVideoLength;

typedef ScenePainter = void Function(SceneCanvas c, double t, SceneStats s);

/// A finished moving scene: choose an activity, then save or share. Nothing
/// to film or trim.
@immutable
class VideoTemplate {
  const VideoTemplate({
    required this.id,
    required this.name,
    required this.sport,
    required this.paint,
    this.needs = const [Metric.distance],
    this.pro = false,
    this.markColour = Colors.white,
    this.markBaseline = 626,
  });

  final String id;
  final String name;

  /// The sport of the sample and the filter; any activity with [needs]
  /// can use it.
  final SportKind sport;
  final ScenePainter paint;

  /// What the activity must have. Other figures show when it has them.
  final List<Metric> needs;
  final bool pro;

  /// The watermark, readable on this scene's bottom right.
  final Color markColour;

  /// How far down the watermark sits: the bottom, unless something is
  /// there.
  final double markBaseline;
}

/// Only Above the Clouds, Lift Off (Francisco, 8 Dec 2026), Fetch
/// (10 Dec 2026) and Carriage Glide (21 Dec 2026) are free.
const videoTemplates = <VideoTemplate>[
  VideoTemplate(
    id: 'above-the-clouds',
    name: 'Above the Clouds',
    sport: SportKind.run,
    paint: paintClouds,
    markColour: Color(0xFF0D0C0A),
  ),
  VideoTemplate(
    id: 'lift-off',
    name: 'Lift Off',
    sport: SportKind.workout,
    paint: paintLift,
    needs: [Metric.time],
  ),
  // Pets and gear (approved by Francisco, 10 Dec 2026); Fetch is free.
  VideoTemplate(
    id: 'fetch',
    name: 'Fetch',
    sport: SportKind.walk,
    paint: paintFetch,
  ),
  VideoTemplate(
    id: 'on-top',
    name: 'On Top',
    sport: SportKind.run,
    paint: paintOnTop,
    markBaseline: 630,
    pro: true,
  ),
  VideoTemplate(
    id: 'king',
    name: 'King of the Savannah',
    sport: SportKind.run,
    paint: paintKing,
    pro: true,
  ),
  VideoTemplate(
    id: 'loud',
    name: 'Loud',
    sport: SportKind.workout,
    needs: [Metric.time],
    paint: paintLoud,
    markBaseline: 500,
    pro: true,
  ),
  VideoTemplate(
    id: 'cap-on',
    name: 'Cap On',
    sport: SportKind.run,
    paint: paintCapOn,
    pro: true,
  ),
  VideoTemplate(
    id: 'gel-boost',
    name: 'Gel Boost',
    sport: SportKind.ride,
    paint: paintGelBoost,
    pro: true,
  ),
  VideoTemplate(
    id: 'road-to-the-summit',
    name: 'Road to the Summit',
    sport: SportKind.hike,
    paint: paintSummit,
    needs: [Metric.elevation],
    pro: true,
  ),
  VideoTemplate(
    id: 'in-bloom',
    name: 'In Bloom',
    sport: SportKind.walk,
    paint: paintBloom,
    pro: true,
  ),
  VideoTemplate(
    id: 'city-lights',
    name: 'City Lights',
    sport: SportKind.run,
    paint: paintCity,
    pro: true,
  ),
  VideoTemplate(
    id: 'open-road',
    name: 'Open Road',
    sport: SportKind.ride,
    paint: paintRoad,
    // Clear of the handlebars.
    markBaseline: 34,
    pro: true,
  ),
  VideoTemplate(
    id: 'tide-line',
    name: 'Tide Line',
    sport: SportKind.walk,
    paint: paintTide,
    markColour: Color(0xFF7A5A30),
    pro: true,
  ),
  // Approved by Francisco, 8 Dec 2026; all Pro.
  VideoTemplate(
    id: 'race-morning',
    name: 'Race Morning',
    sport: SportKind.run,
    paint: paintRaceMorning,
    pro: true,
  ),
  VideoTemplate(
    id: 'rio-sunrise',
    name: 'Rio Sunrise',
    sport: SportKind.run,
    paint: paintRio,
    pro: true,
    markBaseline: 34,
  ),
  VideoTemplate(
    id: 'along-the-thames',
    name: 'Along the Thames',
    sport: SportKind.run,
    paint: paintThames,
    pro: true,
  ),
  VideoTemplate(
    id: 'first-snow',
    name: 'First Snow',
    sport: SportKind.run,
    paint: paintFirstSnow,
    pro: true,
    markColour: Color(0xFF24356B),
  ),
  VideoTemplate(
    id: 'sunflower-sun',
    name: 'Sunflower Sun',
    sport: SportKind.run,
    paint: paintSunflower,
    pro: true,
    markBaseline: 34,
  ),
  VideoTemplate(
    id: 'big-air',
    name: 'Big Air',
    sport: SportKind.ride,
    paint: paintBigAir,
    pro: true,
  ),
  VideoTemplate(
    id: 'golden-lanes',
    name: 'Golden Lanes',
    sport: SportKind.ride,
    paint: paintGoldenLanes,
    pro: true,
  ),
  VideoTemplate(
    id: 'night-beam',
    name: 'Night Beam',
    sport: SportKind.ride,
    paint: paintNightBeam,
    pro: true,
    markBaseline: 34,
  ),
  VideoTemplate(
    id: 'velodrome',
    name: 'Velodrome',
    sport: SportKind.ride,
    paint: paintVelodrome,
    pro: true,
  ),
  VideoTemplate(
    id: 'tulip-fields',
    name: 'Tulip Fields',
    sport: SportKind.ride,
    paint: paintTulipFields,
    pro: true,
    markBaseline: 34,
  ),
  VideoTemplate(
    id: 'leaf-fall',
    name: 'Leaf Fall',
    sport: SportKind.hike,
    paint: paintLeafFall,
    pro: true,
  ),
  VideoTemplate(
    id: 'waterfall',
    name: 'Waterfall',
    sport: SportKind.hike,
    paint: paintWaterfall,
    pro: true,
  ),
  VideoTemplate(
    id: 'northern-lights',
    name: 'Northern Lights',
    sport: SportKind.hike,
    paint: paintNorthernLights,
    pro: true,
    markColour: Color(0xFF12284A),
  ),
  VideoTemplate(
    id: 'snowline',
    name: 'Snowline',
    sport: SportKind.hike,
    paint: paintSnowline,
    needs: [Metric.elevation],
    pro: true,
    markColour: Color(0xFF1D4E89),
  ),
  VideoTemplate(
    id: 'umbrella-street',
    name: 'Umbrella Street',
    sport: SportKind.walk,
    paint: paintUmbrellaStreet,
    pro: true,
    markColour: Color(0xFF274156),
  ),
  VideoTemplate(
    id: 'summer-pier',
    name: 'Summer Pier',
    sport: SportKind.walk,
    paint: paintSummerPier,
    pro: true,
  ),
  VideoTemplate(
    id: 'lavender-sunset',
    name: 'Lavender Sunset',
    sport: SportKind.walk,
    paint: paintLavenderSunset,
    pro: true,
    markBaseline: 34,
  ),
  VideoTemplate(
    id: 'kettle-swing',
    name: 'Kettle Swing',
    sport: SportKind.workout,
    paint: paintKettleSwing,
    needs: [Metric.time],
    pro: true,
  ),
  VideoTemplate(
    id: 'eight-stations',
    name: 'Eight Stations',
    sport: SportKind.workout,
    paint: paintEightStations,
    needs: [Metric.time],
    pro: true,
  ),
  VideoTemplate(
    id: 'round-one',
    name: 'Round One',
    sport: SportKind.workout,
    paint: paintRoundOne,
    needs: [Metric.time],
    pro: true,
    markColour: Color(0xFF1E2A78),
  ),
  VideoTemplate(
    id: 'battle-ropes',
    name: 'Battle Ropes',
    sport: SportKind.workout,
    paint: paintBattleRopes,
    needs: [Metric.time],
    pro: true,
    markBaseline: 34,
  ),
  VideoTemplate(
    id: 'neon-gym',
    name: 'Neon Gym',
    sport: SportKind.workout,
    paint: paintNeonGym,
    needs: [Metric.time],
    pro: true,
  ),
  // Pilates (Francisco, 21 Dec 2026): Carriage Glide is free.
  VideoTemplate(
    id: 'carriage-glide',
    name: 'Carriage Glide',
    sport: SportKind.pilates,
    paint: paintCarriageGlide,
    needs: [Metric.time],
    markColour: Color(0xFF3B2F2A),
  ),
  VideoTemplate(
    id: 'hundred-breaths',
    name: 'Hundred Breaths',
    sport: SportKind.pilates,
    paint: paintHundredBreaths,
    needs: [Metric.time],
    pro: true,
  ),
];

VideoTemplate? videoTemplateById(String? id) =>
    videoTemplates.where((t) => t.id == id).firstOrNull;

/// The moment [t] (seconds) of [template] with [stats], filling [size]
/// (9:16). Previews and the exported file both come from here, so they
/// can't differ.
void paintVideoTemplate(
  Canvas canvas,
  Size size,
  VideoTemplate template,
  double t,
  SceneStats stats, {
  required bool watermark,
  bool figures = true,
}) {
  canvas
    ..save()
    ..clipRect(Offset.zero & size)
    ..scale(size.width / sceneSize.width, size.height / sceneSize.height);
  template.paint(SceneCanvas(canvas, figures: figures), t, stats);
  canvas.restore();
  if (watermark) paintSceneMark(canvas, size, template);
}

/// The watermark where [template] has room for it.
void paintSceneMark(Canvas canvas, Size size, VideoTemplate template) {
  canvas
    ..save()
    ..scale(size.width / sceneSize.width, size.height / sceneSize.height);
  SceneCanvas(canvas).text(
    344,
    template.markBaseline,
    17,
    'run4share',
    weight: FontWeight.w800,
    italic: true,
    align: TextAlign.end,
    color: template.markColour,
  );
  canvas.restore();
}
