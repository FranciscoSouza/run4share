import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/home/strava_photo_strip.dart' show hasRoute;
import 'package:run4share/features/templates/activity_choice.dart';
import 'package:run4share/l10n/l10n.dart';

/// A map video from Templates, step 1: whose route. From an activity's
/// card it starts at the background.
class MapVideoActivityScreen extends StatelessWidget {
  const MapVideoActivityScreen({super.key});

  @override
  Widget build(BuildContext context) => ActivityChoice(
        name: context.l10n.mapVideoTitle,
        steps: 3,
        missingFor: (activity, _) =>
            hasRoute(activity) ? null : context.l10n.mapVideoNoRoute,
        onChosen: (activity) =>
            unawaited(context.push(AppRoutes.routeBackground(activity.id))),
      );
}
