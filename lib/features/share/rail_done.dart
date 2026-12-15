import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

/// Done with this post: Home, as from the Saved screen. Only once it's
/// been saved or shared, so nothing is lost by a tap.
class RailDone extends ConsumerWidget {
  const RailDone({required this.enabled, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RailButton(
        icon: AppIcons.check,
        label: context.l10n.actionDone,
        onTap: !enabled
            ? null
            : () {
                ref.read(creationDraftProvider.notifier).clear();
                ref.read(templateChoiceProvider.notifier).choose(null);
                context.go(AppRoutes.activities);
              },
      );
}
