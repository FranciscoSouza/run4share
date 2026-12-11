import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/l10n/l10n.dart';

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
