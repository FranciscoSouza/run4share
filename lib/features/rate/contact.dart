import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app_info.dart';
import 'package:run4share/app/links.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/app/system.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/l10n/l10n.dart';

/// Opens an email to run4share with only the app's version and the kind of
/// phone filled in; without a mail app, copies the address instead.
Future<void> contactUs(
  BuildContext context,
  WidgetRef ref, {
  required String from,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final phone =
      ref.read(platformProvider) == TargetPlatform.iOS ? 'iPhone' : 'Android';
  ref.track(AnalyticsEvent.contactOpen, {'from': from});
  final opened = await ref.read(systemActionsProvider).openLink(
        AppLinks.contact(
          subject: l10n.contactSubject,
          body: '${l10n.contactPrompt}\n\n\n\n'
              'run4share ${AppInfo.version}, $phone',
        ),
      );
  if (opened) return;
  await Clipboard.setData(const ClipboardData(text: AppLinks.email));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(l10n.contactCopied(AppLinks.email))),
    );
}
