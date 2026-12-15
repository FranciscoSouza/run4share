import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/side_rail.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// The look shared by the own-video steps: dark, the video above, a panel
/// with the step's controls below.
class OwnVideoFrame extends StatelessWidget {
  const OwnVideoFrame({
    required this.title,
    required this.stage,
    required this.panel,
    this.action,
    super.key,
  });

  final String title;

  /// The next step: in the bar, or the blue one of the rail.
  final ({String label, IconData icon, VoidCallback? onTap})? action;

  /// Null while there is nothing to show yet.
  final Widget? stage;
  final WidgetBuilder panel;

  Widget _railPage(BuildContext context) {
    final stage = this.stage;
    if (stage == null) return const StageLoading();
    return StagePage(
      stage: stage,
      title: title,
      controls: [Builder(builder: panel)],
      padControls: false,
      railBottom: [
        if (action case final action?)
          RailButton(
            icon: action.icon,
            label: action.label,
            primary: true,
            onTap: action.onTap,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.dark,
        child: Builder(
          builder: (context) => context.windowShape.hasRail
              ? _railPage(context)
              : Scaffold(
                  appBar: AppBar(
                    leading: IconButton(
                      icon: const Icon(AppIcons.back, size: 30),
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => context.pop(),
                    ),
                    title: Text(title),
                    actions: [
                      if (action case final action?)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.md),
                          child: AppPill(
                            label: action.label,
                            // Next has none there.
                            icon: action.icon == AppIcons.right
                                ? null
                                : action.icon,
                            onPressed: action.onTap,
                          ),
                        ),
                    ],
                  ),
                  body: stage == null
                      ? const Center(child: CircularProgressIndicator())
                      : Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.xl,
                                  AppSpacing.sm,
                                  AppSpacing.xl,
                                  AppSpacing.lg,
                                ),
                                child: Center(child: stage),
                              ),
                            ),
                            Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(28),
                                ),
                              ),
                              padding: EdgeInsets.only(
                                bottom: MediaQuery.paddingOf(context).bottom,
                              ),
                              child: AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                alignment: Alignment.topCenter,
                                child: Builder(builder: panel),
                              ),
                            ),
                          ],
                        ),
                ),
        ),
      );
}
