import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';

/// Set once the sheet has been shown, answered or not.
const analyticsAskedPreference = 'analytics.asked';

/// Whether to ask now: never answered (here or in Settings) and never
/// shown. Marks it shown if so. Called after an image is saved to Photos
/// (Francisco, 29 Nov 2026: not on Home).
Future<bool> shouldAskAnalytics(WidgetRef ref) async {
  if (ref.read(analyticsConsentProvider) != null) return false;
  final db = ref.read(appDatabaseProvider);
  if (await db.readPreference(analyticsAskedPreference) == 'true') {
    return false;
  }
  await db.writePreference(analyticsAskedPreference, 'true');
  return true;
}

/// "Help improve run4share?" with Allow and No thanks. Swiping it away
/// answers nothing: collection stays off, and Settings can turn it on.
Future<void> showAnalyticsAskSheet(BuildContext context, WidgetRef ref) async {
  final allow = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => const _AskSheet(),
  );
  if (allow != null) {
    await ref.read(analyticsConsentProvider.notifier).answer(allow: allow);
  }
}

class _AskSheet extends StatelessWidget {
  const _AskSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.chart, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.analyticsAskTitle,
              style: theme.textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.analyticsAskBody,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l10n.analyticsAllow,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(l10n.analyticsDecline),
            ),
          ],
        ),
      ),
    );
  }
}
