import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

/// A picture and what can be done with it, where the controls are in a
/// [SideRail]: beside each other on an open Duo, one above the other on a
/// closed one. Ordinary phones keep each screen's own layout.
class StagePage extends StatelessWidget {
  const StagePage({
    required this.stage,
    this.title,
    this.subtitle,
    this.badge,
    this.controls = const [],
    this.padControls = true,
    this.footer,
    this.railTop = const [RailBack()],
    this.railBottom = const [],
    super.key,
  });

  /// The picture; it's given as much room as there is.
  final Widget stage;
  final String? title;
  final String? subtitle;

  /// Beside the title, e.g. PRO.
  final Widget? badge;
  final List<Widget> controls;

  /// False: the controls bring their own margins.
  final bool padControls;

  /// The buttons, always in view.
  final Widget? footer;
  final List<Widget> railTop;
  final List<Widget> railBottom;

  @override
  Widget build(BuildContext context) {
    final wide = context.windowShape.isWide;
    return RailScaffold(
      top: railTop,
      bottom: railBottom,
      body: !wide
          ? StageColumn(
              stage: stage,
              title: title,
              subtitle: subtitle,
              badge: badge,
              controls: controls,
              padControls: padControls,
              footer: footer,
              // The picture says what it is; a closed Duo is short.
              showTitle: false,
            )
          : TwoPanes(
              left: SafeArea(
                minimum: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: Center(child: stage),
                ),
              ),
              right: SafeArea(
                minimum: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: _side,
                      child: _Titles(
                        title: title,
                        subtitle: subtitle,
                        badge: badge,
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.lg,
                            ) +
                            (padControls ? _side : EdgeInsets.zero),
                        children: controls,
                      ),
                    ),
                    if (footer != null) Padding(padding: _side, child: footer),
                  ],
                ),
              ),
            ),
    );
  }
}

const _side = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

/// The picture over its title and controls: a closed Duo's page, or the
/// half beside a list on an open one.
class StageColumn extends StatelessWidget {
  const StageColumn({
    required this.stage,
    this.title,
    this.subtitle,
    this.badge,
    this.controls = const [],
    this.padControls = true,
    this.footer,
    this.showTitle = true,
    super.key,
  });

  final Widget stage;
  final String? title;
  final String? subtitle;
  final Widget? badge;
  final List<Widget> controls;

  /// False: the controls bring their own margins.
  final bool padControls;
  final Widget? footer;
  final bool showTitle;

  @override
  Widget build(BuildContext context) => SafeArea(
        minimum: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: LayoutBuilder(
          builder: (context, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: _side,
                  child: Center(child: stage),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (showTitle)
                Padding(
                  padding: _side,
                  child: _Titles(
                    title: title,
                    subtitle: subtitle,
                    badge: badge,
                    centred: true,
                  ),
                ),
              if (controls.isNotEmpty)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: box.maxHeight * 0.4),
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: AppSpacing.md) +
                        (padControls ? _side : EdgeInsets.zero),
                    children: controls,
                  ),
                ),
              if (footer != null) Padding(padding: _side, child: footer),
            ],
          ),
        ),
      );
}

class _Titles extends StatelessWidget {
  const _Titles({
    required this.title,
    required this.subtitle,
    required this.badge,
    this.centred = false,
  });

  final String? title;
  final String? subtitle;
  final Widget? badge;
  final bool centred;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final align = centred ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Row(
            mainAxisAlignment:
                centred ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: text.displaySmall?.copyWith(
                      fontSize: centred ? 26 : 32,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: AppSpacing.sm),
                badge!,
              ],
            ],
          ),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            style: text.bodySmall,
            textAlign: align,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        if (centred) const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// [body] under an app bar on a phone. Where there's a rail, [body] is
/// the whole page: a [StagePage], or [StageLoading] until it's ready.
class BarOrRail extends StatelessWidget {
  const BarOrRail({
    required this.title,
    required this.body,
    this.bar,
    this.actions = const [],
    super.key,
  });

  final String title;

  /// In the title's place on the app bar.
  final Widget? bar;
  final List<Widget> actions;
  final Widget body;

  @override
  Widget build(BuildContext context) => context.windowShape.hasRail
      ? body
      : Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(AppIcons.back, size: 30),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => context.pop(),
            ),
            title: bar ?? Text(title),
            actions: actions,
          ),
          body: body,
        );
}

/// A page whose picture isn't there yet.
class StageLoading extends StatelessWidget {
  const StageLoading({super.key});

  @override
  Widget build(BuildContext context) {
    const wait = Center(child: CircularProgressIndicator());
    return context.windowShape.hasRail
        ? const RailScaffold(top: [RailBack()], body: wait)
        : wait;
  }
}
