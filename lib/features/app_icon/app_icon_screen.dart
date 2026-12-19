import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/app_icon/app_icon.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';

/// Settings › App icon: the default icon and 11 more with Pro.
class AppIconScreen extends ConsumerWidget {
  const AppIconScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isPro = ref.watch(isProProvider);
    final current = ref.watch(appIconProvider).value ?? AppIconStyle.standard;
    final android = ref.read(platformProvider) == TargetPlatform.android;
    final more = AppIconStyle.values.where((s) => s.needsPro).length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 30),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.settingsAppIcon),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                children: [
                  Text(l10n.appIconBody, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.lg),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 0.78,
                    children: [
                      for (final style in AppIconStyle.values)
                        _IconChoice(
                          style: style,
                          selected: style == current,
                          locked: style.needsPro && !isPro,
                          onTap: () => _choose(context, ref, style),
                        ),
                    ],
                  ),
                  if (android && isPro) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.appIconAndroid,
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            if (!isPro)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.appIconMore(more),
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                l10n.settingsProSubtitle,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        AppPill(
                          label: l10n.actionUnlock,
                          onPressed: () => _openPro(context, ref),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openPro(BuildContext context, WidgetRef ref) {
    ref.track(AnalyticsEvent.proGate, {'feature': 'app_icon'});
    unawaited(context.push(AppRoutes.pro));
  }

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    AppIconStyle style,
  ) async {
    if (style.needsPro && !ref.read(isProProvider)) {
      _openPro(context, ref);
      return;
    }
    if (style == ref.read(appIconProvider).value) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.appIconFailed;
    ref.track(AnalyticsEvent.appIcon, {'icon': style.name});
    if (!await ref.read(appIconProvider.notifier).choose(style)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed)));
    }
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.style,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final AppIconStyle style;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final name = context.l10n.appIconName(style.name);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? primary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                              width: 0.5,
                            ),
                          ),
                          child: Image.asset(style.preview, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),
                  if (locked)
                    const Positioned(top: -6, right: -6, child: ProBadge()),
                  if (selected)
                    Positioned(
                      bottom: -4,
                      right: -4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.colorScheme.surface,
                            width: 2,
                          ),
                        ),
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          AppIcons.check,
                          size: 14,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w700 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
