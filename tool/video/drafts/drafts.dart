import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/video/video_templates.dart';

import 'scenes_player.dart';
import 'scenes_welcome.dart';

/// Video templates waiting for approval: not in the app until then.
const draftVideoTemplates = <VideoTemplate>[
  VideoTemplate(
    id: 'now-playing',
    name: 'Now Playing',
    sport: SportKind.run,
    paint: paintNowPlaying,
    markColour: Color(0xFF14202B),
  ),
  // Not a template: the welcome's Depth page.
  VideoTemplate(
    id: 'welcome-depth',
    name: 'Depth',
    sport: SportKind.ride,
    paint: paintStepBehind,
  ),
];
