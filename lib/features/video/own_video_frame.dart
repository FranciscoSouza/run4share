import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';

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
  final Widget? action;

  /// Null while there is nothing to show yet.
  final Widget? stage;
  final WidgetBuilder panel;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.dark,
        child: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(AppIcons.back, size: 30),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => context.pop(),
              ),
              title: Text(title),
              actions: [
                if (action case final action?)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: action,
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
                          color: Theme.of(context).colorScheme.surfaceContainer,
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
