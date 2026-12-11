import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/templates/activity_choice.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/l10n/l10n.dart';

/// "Use your own video", step 1: whose stats go on it.
class OwnVideoActivityScreen extends StatelessWidget {
  const OwnVideoActivityScreen({super.key});

  @override
  Widget build(BuildContext context) => ActivityChoice(
        name: context.l10n.ownVideoTitle,
        steps: 3,
        // Every activity has a time, so every one will do.
        missingFor: (_, __) => null,
        onChosen: (activity) =>
            unawaited(context.push(AppRoutes.ownVideoPick(activity.id))),
      );
}

/// Opens [path] for [activityId]; false, with a message, when it can't be
/// read.
Future<bool> openClip(
  BuildContext context,
  WidgetRef ref, {
  required int activityId,
  required String path,
  required String from,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.l10n.ownVideoUnreadable;
  final analytics = ref.read(analyticsProvider);
  final news = ref.read(newItemsProvider.notifier);
  try {
    await ref.read(ownVideoProvider.notifier).open(activityId, path);
    analytics.event(AnalyticsEvent.videoPicked, {'from': from, 'picked': true});
    news.used(ownVideoNewId);
    return true;
  } on Object catch (error) {
    debugPrint('Clip can not be used: $error');
    analytics.event(
      AnalyticsEvent.videoPicked,
      {'from': from, 'picked': false, 'reason': 'unreadable'},
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    return false;
  }
}

/// The system's video picker, straight away; the chosen clip goes on to
/// "Choose the moment" in place of this screen. The phone may take a
/// while to hand over a long clip, hence the wheel.
class OwnVideoPickScreen extends ConsumerStatefulWidget {
  const OwnVideoPickScreen({required this.activityId, super.key});

  final int activityId;

  @override
  ConsumerState<OwnVideoPickScreen> createState() => _OwnVideoPickScreenState();
}

class _OwnVideoPickScreenState extends ConsumerState<OwnVideoPickScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_pick()));
  }

  Future<void> _pick() async {
    final router = GoRouter.of(context);
    String? path;
    try {
      path = await ref.read(pickVideoProvider)();
    } on Object catch (error) {
      debugPrint('Video picker failed: $error');
    }
    if (!mounted) return;
    final opened = path != null &&
        await openClip(
          context,
          ref,
          activityId: widget.activityId,
          path: path,
          from: 'templates',
        );
    if (!mounted) return;
    if (opened) {
      unawaited(router.pushReplacement(AppRoutes.ownVideoMoment));
    } else {
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(AppIcons.back, size: 30),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
}
