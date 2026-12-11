import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/reminders/reminder_service.dart';
import 'package:run4share/features/reminders/reminders.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';

/// Set once the sheet has been shown, answered or not.
const reminderAskedPreference = 'reminders.asked';

/// Whether to ask now (after an image is saved): once, only with a health
/// source connected, since only its workouts can be noticed. Marks it
/// shown if so.
Future<bool> shouldAskReminder(WidgetRef ref) async {
  if (ref.read(remindersProvider)) return false;
  if (!ref.read(healthConnectProvider).connected) return false;
  final db = ref.read(appDatabaseProvider);
  final can = ref.read(canRemindProvider.future);
  if (await db.readPreference(reminderAskedPreference) == 'true') return false;
  if (!await can) return false;
  await db.writePreference(reminderAskedPreference, 'true');
  return true;
}

/// "Want a nudge after your next workout?". The phone's own question
/// comes only after Yes.
Future<void> showReminderAskSheet(BuildContext context, WidgetRef ref) async {
  final yes = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => const _AskSheet(),
  );
  if (yes != true || !context.mounted) return;
  await turnOnReminders(context, ref, from: 'ask');
}

/// Turns reminders on and says how it went.
Future<void> turnOnReminders(
  BuildContext context,
  WidgetRef ref, {
  required String from,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(reminderServiceProvider);
  final answer = await ref.read(remindersProvider.notifier).turnOn(from: from);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          switch (answer) {
            ReminderAnswer.on => l10n.reminderOn,
            ReminderAnswer.onWithoutRefresh => l10n.reminderRefreshOff,
            ReminderAnswer.notificationsOff => l10n.reminderNotificationsOff,
            ReminderAnswer.backgroundOff => l10n.reminderBackgroundOff,
          },
        ),
        action: answer == ReminderAnswer.notificationsOff ||
                answer == ReminderAnswer.onWithoutRefresh
            ? SnackBarAction(
                label: l10n.reminderOpenSettings,
                onPressed: () => unawaited(service.openSettings()),
              )
            : null,
      ),
    );
}

class _AskSheet extends StatelessWidget {
  const _AskSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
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
          children: [
            Icon(AppIcons.bell, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.reminderAskTitle,
              style: theme.textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.reminderAskBody,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l10n.reminderAskYes,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(l10n.reminderAskNo),
            ),
          ],
        ),
      ),
    );
  }
}
