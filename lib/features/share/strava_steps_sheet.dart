import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';

/// 'true' once "Don't show these steps again" was ticked: Add to Strava
/// then opens the activity straight away.
const stravaStepsHiddenPreference = 'share.strava.steps.hidden';

/// Whether Add to Strava should show its steps first.
Future<bool> shouldShowStravaSteps(WidgetRef ref) async =>
    await ref
        .read(appDatabaseProvider)
        .readPreference(stravaStepsHiddenPreference) !=
    'true';

/// After the image or video is in Photos (phase 40): the steps the first
/// times, then the activity [stravaId] in Strava. [say] shows a short line
/// (a snackbar on Share, the status line on video screens).
Future<void> continueToStrava(
  BuildContext context,
  WidgetRef ref, {
  required String activityName,
  required String stravaId,
  required ValueChanged<String> say,
  bool video = false,
}) async {
  final l10n = context.l10n;
  final actions = ref.read(shareActionsProvider);
  final db = ref.read(appDatabaseProvider);
  ref.read(newItemsProvider.notifier).used(stravaShareNewId);
  if (await shouldShowStravaSteps(ref)) {
    if (!context.mounted) return;
    final answer = await showStravaStepsSheet(
      context,
      activityName: activityName,
      video: video,
    );
    if (answer == null) return;
    if (answer.hide) {
      await db.writePreference(stravaStepsHiddenPreference, 'true');
    }
    ref.track(AnalyticsEvent.stravaSteps, {
      'answer': answer.open ? 'open' : 'not_now',
      'hide': answer.hide ? 1 : 0,
      'kind': video ? 'video' : 'image',
    });
    if (!answer.open) return;
  } else {
    say(l10n.shareStravaOpening(activityName));
  }
  if (!await actions.openStravaActivity(stravaId)) {
    ref.track(AnalyticsEvent.exportFailed, {'reason': 'strava_open'});
    say(l10n.shareStravaFailed);
  }
}

/// What the person chose in the sheet.
typedef StravaStepsAnswer = ({bool open, bool hide});

/// After the image is saved: how to add it to the Strava activity, which
/// Strava's API doesn't let apps do (phase 40). Null when swiped away.
/// The activity's name sits in the text, never on the button, so a long
/// name or emojis wrap instead of breaking the button.
Future<StravaStepsAnswer?> showStravaStepsSheet(
  BuildContext context, {
  required String activityName,
  bool video = false,
}) =>
    showModalBottomSheet<StravaStepsAnswer>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      // The sheet's surface comes from the route's theme (the app's light
      // one), not from Share's dark Theme: set it here, or the dark
      // theme's white text lands on white (17 Dec 2026, iPhone).
      backgroundColor: AppTheme.dark.colorScheme.surfaceContainerLow,
      builder: (context) => Theme(
        data: AppTheme.dark,
        child: _StepsSheet(activityName: activityName, video: video),
      ),
    );

class _StepsSheet extends StatefulWidget {
  const _StepsSheet({required this.activityName, required this.video});

  final String activityName;
  final bool video;

  @override
  State<_StepsSheet> createState() => _StepsSheetState();
}

class _StepsSheetState extends State<_StepsSheet> {
  bool _hide = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final steps = [
      l10n.shareStravaStepEdit,
      if (widget.video)
        l10n.shareStravaStepVideo
      else
        l10n.shareStravaStepPhotos,
      l10n.shareStravaStepCover,
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.success40.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(AppRadius.thumb),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 2,
                ),
                child: Row(
                  children: [
                    const Icon(AppIcons.check, size: 18),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.savedTitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.shareStravaTitle, style: theme.textTheme.displaySmall),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.shareStravaBody(widget.activityName), style: muted),
            const SizedBox(height: AppSpacing.lg),
            for (final (index, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      foregroundColor: theme.colorScheme.onSurface,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(step, style: theme.textTheme.bodyLarge),
                    ),
                  ],
                ),
              ),
            CheckboxListTile(
              value: _hide,
              onChanged: (value) => setState(() => _hide = value ?? false),
              title: Text(l10n.shareStravaDontShow, style: muted),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l10n.shareStravaOpen,
              onPressed: () =>
                  Navigator.pop(context, (open: true, hide: _hide)),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, (open: false, hide: _hide)),
              child: Text(l10n.shareStravaNotNow),
            ),
          ],
        ),
      ),
    );
  }
}
