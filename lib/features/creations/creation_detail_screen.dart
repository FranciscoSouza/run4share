import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/creations/creation_image.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/remote/remote_flags.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/video/clip_view.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/side_rail.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// One creation: share it again, edit it, or delete it.
class CreationDetailScreen extends ConsumerWidget {
  const CreationDetailScreen({
    required this.creationId,
    this.embedded = false,
    super.key,
  });

  final int creationId;

  /// Beside My Creations, on an open Duo.
  final bool embedded;

  Future<void> _share(WidgetRef ref, Creation creation) async {
    ref.track(AnalyticsEvent.creationShareAgain);
    final file = await ref.read(creationRepositoryProvider).file(creation);
    await ref.read(shareActionsProvider).shareFile(file.path);
  }

  /// Reopens the editor with the saved settings, if the activity and the
  /// original photo are still there.
  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Creation creation,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

    final creations = ref.read(creationRepositoryProvider);
    if (creations.recapOf(creation) case final recap?) {
      if (!ref.read(recapEnabledProvider)) return say(l10n.recapOff);
      if (mapColourById(recap.photoId) == null &&
          await ref
                  .read(photoLibraryProvider)
                  .thumbnail(recap.photoId, size: 64) ==
              null) {
        return say(l10n.creationPhotoGone);
      }
      ref
        ..track(AnalyticsEvent.creationEditAgain)
        ..read(recapProvider.notifier).recap = recap;
      if (context.mounted) unawaited(context.push(AppRoutes.recap));
      return;
    }
    final draft = creations.settingsOf(creation);
    final map = creations.mapVideoOf(creation);
    final activityId = draft?.activityId ?? map?.activityId;
    final photoId = draft?.photoId ?? map?.photoId;
    if (activityId == null || photoId == null) {
      return say(l10n.creationEditUnavailable);
    }
    final activity =
        await ref.read(activityRepositoryProvider).byId(activityId);
    if (activity == null) return say(l10n.creationActivityGone);
    if (mapColourById(photoId) == null) {
      final photo =
          await ref.read(photoLibraryProvider).thumbnail(photoId, size: 64);
      if (photo == null) return say(l10n.creationPhotoGone);
    }

    ref.track(AnalyticsEvent.creationEditAgain);
    if (draft == null) {
      ref.read(mapVideoProvider.notifier).video = map;
      if (context.mounted) unawaited(context.push(AppRoutes.mapVideo));
      return;
    }
    ref
      ..read(templateChoiceProvider.notifier).choose(null)
      ..read(creationDraftProvider.notifier).set(draft);
    if (context.mounted) unawaited(context.push(AppRoutes.editor));
  }

  static bool _editable(WidgetRef ref, Creation creation) {
    final creations = ref.read(creationRepositoryProvider);
    return creations.settingsOf(creation) != null ||
        creations.mapVideoOf(creation) != null ||
        creations.recapOf(creation) != null;
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Creation creation,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.creationDeleteTitle),
        content: Text(l10n.creationDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(creationRepositoryProvider).delete(creation);
    ref.track(AnalyticsEvent.creationDelete);
    if (!embedded && context.mounted) context.pop();
  }

  Widget _picture(Creation creation) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card + 8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 30,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card + 8),
          child: creation.isVideo
              ? _Video(creation: creation)
              : CreationImage(creation: creation),
        ),
      );

  Widget _buttons(BuildContext context, WidgetRef ref, Creation creation) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: AppButton(
            label: l10n.creationShareAgain,
            icon: AppIcons.share,
            onPressed: () => _share(ref, creation),
          ),
        ),
        // The user's own clips can't be edited again yet.
        if (!creation.isVideo || _editable(ref, creation)) ...[
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: AppButton(
              label: l10n.actionEdit,
              variant: AppButtonVariant.secondary,
              onPressed: () => _edit(context, ref, creation),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final creation = ref.watch(creationByIdProvider(creationId)).value;
    final locale = Localizations.localeOf(context).toString();

    if (embedded || context.windowShape.hasRail) {
      final delete = IconButton(
        icon: Icon(AppIcons.trash, color: theme.colorScheme.error),
        tooltip: l10n.actionDelete,
        onPressed:
            creation == null ? null : () => _delete(context, ref, creation),
      );
      if (creation == null) {
        return embedded
            ? const SizedBox.shrink()
            : const RailScaffold(
                top: [RailBack()],
                body: SizedBox.shrink(),
              );
      }
      final day =
          DateFormat('d MMM · HH:mm', locale).format(creation.createdAt);
      final stage = _picture(creation);
      final buttons = _buttons(context, ref, creation);
      return embedded
          ? StageColumn(
              stage: stage,
              title: creation.activityName,
              subtitle: day,
              badge: delete,
              footer: buttons,
            )
          : StagePage(
              stage: stage,
              title: creation.activityName,
              subtitle: day,
              footer: buttons,
              railBottom: [
                RailButton(
                  icon: AppIcons.trash,
                  label: l10n.actionDelete,
                  onTap: () => _delete(context, ref, creation),
                ),
              ],
            );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 30),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: creation == null
            ? null
            : Column(
                children: [
                  Text(creation.activityName),
                  Text(
                    DateFormat(
                      'd MMM · HH:mm',
                      locale,
                    ).format(creation.createdAt),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
        actions: [
          if (creation != null)
            IconButton(
              icon: Icon(AppIcons.trash, color: theme.colorScheme.error),
              tooltip: l10n.actionDelete,
              onPressed: () => _delete(context, ref, creation),
            ),
        ],
      ),
      body: creation == null
          ? const SizedBox.shrink()
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xxl + 8,
                        AppSpacing.lg,
                        AppSpacing.xxl + 8,
                        AppSpacing.lg,
                      ),
                      child: Center(
                        child: _picture(creation),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _buttons(context, ref, creation),
                  ),
                ],
              ),
            ),
    );
  }
}

/// A video creation, playing in a loop.
class _Video extends ConsumerWidget {
  const _Video({required this.creation});

  final Creation creation;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AspectRatio(
        aspectRatio: creation.width / creation.height,
        child: FutureBuilder(
          future: ref.watch(creationRepositoryProvider).file(creation),
          builder: (context, snapshot) => switch (snapshot.data) {
            final file? => ref.watch(clipViewProvider)(VideoClip(file.path)),
            null => const SizedBox.expand(),
          },
        ),
      );
}
