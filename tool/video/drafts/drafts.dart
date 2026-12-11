import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/video/video_templates.dart';

import 'scenes_gear.dart';
import 'scenes_pets.dart';
import 'scenes_welcome.dart';

/// Video templates waiting for approval: not in the app until then.
const draftVideoTemplates = <VideoTemplate>[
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
  ),
  VideoTemplate(
    id: 'king',
    name: 'King of the Savannah',
    sport: SportKind.run,
    paint: paintKing,
  ),
  VideoTemplate(
    id: 'now-playing',
    name: 'Now Playing',
    sport: SportKind.run,
    paint: paintNowPlaying,
    markColour: Color(0xFF14202B),
  ),
  VideoTemplate(
    id: 'loud',
    name: 'Loud',
    sport: SportKind.workout,
    needs: [],
    paint: paintLoud,
    markBaseline: 500,
  ),
  VideoTemplate(
    id: 'cap-on',
    name: 'Cap On',
    sport: SportKind.run,
    paint: paintCapOn,
  ),
  VideoTemplate(
    id: 'gel-boost',
    name: 'Gel Boost',
    sport: SportKind.ride,
    paint: paintGelBoost,
  ),
  // Not a template: the welcome's Depth page.
  VideoTemplate(
    id: 'welcome-depth',
    name: 'Depth',
    sport: SportKind.ride,
    paint: paintStepBehind,
  ),
];
