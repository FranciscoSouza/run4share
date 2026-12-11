import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/app_info.dart';
import 'package:run4share/app/brand.dart';
import 'package:run4share/app/links.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/system.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/health/connect_health.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/lab/lab.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_store.dart';
import 'package:run4share/features/rate/contact.dart';
import 'package:run4share/features/reminders/reminder_ask_sheet.dart';
import 'package:run4share/features/reminders/reminders.dart';
import 'package:run4share/features/settings/language.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/strava/strava_connection.dart';
import 'package:run4share/features/strava/strava_models.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/grouped_list.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/segmented_toggle.dart';

/// Settings, opened from the gear on either tab.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final units = ref.watch(unitsProvider);
    final strava = ref.watch(stravaConnectionProvider).value;
    final stravaDemo = ref.watch(stravaDemoProvider);
    final isPro = ref.watch(isProProvider);
    final hubConnected = ref.watch(healthConnectProvider).connected;
    final pretendPro = ref.watch(pretendProProvider);
    final privacy = ref.watch(routePrivacyProvider);
    final reminders = ref.watch(remindersProvider);
    final canRemind = ref.watch(canRemindProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 30),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.settingsTitle),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          children: [
            SectionLabel(l10n.settingsSectionSources),
            GroupedListCard(
              children: [
                GroupedListTile(
                  icon: AppIcons.link,
                  title: Brand.strava,
                  subtitle: switch (strava) {
                    null => l10n.settingsNotConnected,
                    StravaSession(:final athleteName?) =>
                      l10n.stravaConnectedAs(athleteName),
                    _ => l10n.stravaConnected,
                  },
                  trailing: strava == null
                      ? _connect(
                          l10n,
                          () => context.push(AppRoutes.connectStrava),
                        )
                      : AppPill(
                          label: l10n.actionDisconnect,
                          variant: AppPillVariant.destructive,
                          onPressed: () => _disconnect(context, ref),
                        ),
                ),
                if (healthSourceFor(ref.read(platformProvider))
                    case final source?)
                  GroupedListTile(
                    icon: source == HealthSource.appleHealth
                        ? AppIcons.heart
                        : AppIcons.pulse,
                    title: source == HealthSource.appleHealth
                        ? Brand.appleHealth
                        : Brand.healthConnect,
                    // Health Connect on Android, Apple Health on iPhone.
                    subtitle: hubConnected
                        ? l10n.stravaConnected
                        : l10n.settingsNotConnected,
                    trailing: hubConnected
                        ? AppPill(
                            label: l10n.actionDisconnect,
                            variant: AppPillVariant.destructive,
                            onPressed: () => _disconnectHub(context, ref),
                          )
                        : _connect(
                            l10n,
                            () => connectHealthConnect(context, ref),
                          ),
                  ),
              ],
            ),
            SectionLabel(l10n.settingsSectionPurchase),
            GroupedListCard(
              children: [
                GroupedListTile(
                  icon: AppIcons.star,
                  title: Brand.pro,
                  subtitle: isPro ? l10n.proThanks : l10n.settingsProSubtitle,
                  trailing: isPro
                      ? Icon(AppIcons.check, color: theme.colorScheme.primary)
                      : AppPill(
                          label: l10n.actionUnlock,
                          onPressed: () {
                            ref.track(AnalyticsEvent.proGate, {
                              'feature': 'settings',
                            });
                            unawaited(context.push(AppRoutes.pro));
                          },
                        ),
                ),
                GroupedListTile(
                  icon: AppIcons.refresh,
                  title: l10n.settingsRestore,
                  onTap: () => _restore(context, ref),
                ),
              ],
            ),
            SectionLabel(l10n.settingsSectionPreferences),
            GroupedListCard(
              children: [
                GroupedListTile(
                  icon: AppIcons.ruler,
                  title: l10n.settingsUnits,
                  trailing: SegmentedToggle<Units>(
                    options: [
                      (Units.km, l10n.unitKm),
                      (Units.mi, l10n.unitMi),
                    ],
                    selected: units,
                    onChanged: ref.read(unitsProvider.notifier).select,
                  ),
                ),
                GroupedListTile(
                  icon: AppIcons.globe,
                  title: l10n.settingsLanguage,
                  subtitle: ref.watch(languageProvider) == null
                      ? l10n.settingsLanguageSubtitle(l10n.languageName)
                      : l10n.languageName,
                  onTap: () => _chooseLanguage(context, ref),
                ),
                if (canRemind)
                  GroupedListTile(
                    icon: AppIcons.bell,
                    title: l10n.reminderTitle,
                    subtitle: l10n.reminderSubtitle(hubName(ref)),
                    onTap: () => _setReminders(context, ref, on: !reminders),
                    trailing: Switch(
                      value: reminders,
                      onChanged: (on) => _setReminders(context, ref, on: on),
                    ),
                  ),
              ],
            ),
            SectionLabel(l10n.settingsSectionPrivacy),
            GroupedListCard(
              children: [
                GroupedListTile(
                  icon: AppIcons.route,
                  title: l10n.routeHideTitle,
                  subtitle: l10n.routeHideSubtitle,
                  onTap: () => _hideRouteEnds(ref, hide: !privacy.hide),
                  trailing: Switch(
                    value: privacy.hide,
                    onChanged: (hide) => _hideRouteEnds(ref, hide: hide),
                  ),
                ),
                if (privacy.hide) _RouteHideAmount(privacy: privacy),
                GroupedListTile(
                  icon: AppIcons.shield,
                  title: l10n.settingsPrivacy,
                  onTap: () {
                    ref.track(AnalyticsEvent.privacyOpen);
                    unawaited(
                      ref
                          .read(systemActionsProvider)
                          .openPage(AppLinks.privacyPolicy),
                    );
                  },
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.xs,
                0,
              ),
              child: Text(l10n.routeHideWhy, style: theme.textTheme.bodySmall),
            ),
            SectionLabel(l10n.settingsSectionHelp),
            GroupedListCard(
              children: [
                GroupedListTile(
                  icon: AppIcons.mail,
                  title: l10n.contactTitle,
                  subtitle: AppLinks.email,
                  onTap: () => contactUs(context, ref, from: 'settings'),
                ),
                GroupedListTile(
                  icon: AppIcons.intro,
                  title: l10n.settingsShowIntro,
                  onTap: () {
                    ref.track(AnalyticsEvent.introReplay);
                    unawaited(
                      context.push(AppRoutes.onboarding, extra: true),
                    );
                  },
                ),
              ],
            ),
            SectionLabel(l10n.settingsSectionAbout),
            GroupedListCard(
              children: [
                GroupedListTile(
                  icon: AppIcons.sparkle,
                  title: l10n.settingsRate,
                  subtitle: ref.read(platformProvider) == TargetPlatform.iOS
                      ? l10n.settingsRateSubtitleApple
                      : l10n.settingsRateSubtitlePlay,
                  onTap: () {
                    ref.track(AnalyticsEvent.rateTap);
                    unawaited(
                      ref.read(systemActionsProvider).openStoreListing(),
                    );
                  },
                ),
                GroupedListTile(
                  icon: AppIcons.invite,
                  title: l10n.settingsInvite,
                  subtitle: l10n.settingsInviteSubtitle,
                  onTap: () => context.push(AppRoutes.invite),
                ),
                GroupedListTile(
                  icon: AppIcons.chart,
                  title: l10n.settingsAnalytics,
                  subtitle: l10n.settingsAnalyticsSubtitle,
                  onTap: () => _setAnalytics(
                    ref,
                    allow: ref.read(analyticsConsentProvider) != true,
                  ),
                  trailing: Switch(
                    value: ref.watch(analyticsConsentProvider) ?? false,
                    onChanged: (allow) => _setAnalytics(ref, allow: allow),
                  ),
                ),
              ],
            ),
            if (labVisible) ...[
              SectionLabel(l10n.settingsSectionLab),
              GroupedListCard(
                children: [
                  GroupedListTile(
                    icon: AppIcons.flask,
                    title: l10n.labStravaDemo,
                    subtitle: l10n.labStravaDemoSubtitle,
                    onTap: () => _setStravaDemo(ref, enabled: !stravaDemo),
                    trailing: Switch(
                      value: stravaDemo,
                      onChanged: (enabled) =>
                          _setStravaDemo(ref, enabled: enabled),
                    ),
                  ),
                  GroupedListTile(
                    icon: AppIcons.star,
                    title: l10n.labPretendPro,
                    subtitle: l10n.labPretendProSubtitle,
                    onTap: () => ref
                        .read(pretendProProvider.notifier)
                        .setEnabled(enabled: !pretendPro),
                    trailing: Switch(
                      value: pretendPro,
                      onChanged: (enabled) => ref
                          .read(pretendProProvider.notifier)
                          .setEnabled(enabled: enabled),
                    ),
                  ),
                  // Phase 29's trial, English only: it goes when the real
                  // video screens are in.
                  GroupedListTile(
                    icon: AppIcons.video,
                    title: 'Video trial',
                    subtitle: 'Put stickers on a clip and time it',
                    onTap: () => context.push(AppRoutes.videoTrial),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xs,
                  AppSpacing.sm,
                  AppSpacing.xs,
                  0,
                ),
                child: Text(l10n.labFootnote, style: theme.textTheme.bodySmall),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                l10n.settingsVersion(AppInfo.version),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The phone's per-app language screen; on phones without one (Android
  /// 12 and older) a list inside run4share.
  Future<void> _chooseLanguage(BuildContext context, WidgetRef ref) async {
    ref.track(AnalyticsEvent.languageOpen);
    if (await ref.read(systemActionsProvider).openAppLanguage()) return;
    if (!context.mounted) return;
    final l10n = context.l10n;
    final current = ref.read(languageProvider);
    final choice = await showModalBottomSheet<_LanguageChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: RadioGroup<Locale?>(
          groupValue: current,
          onChanged: (locale) =>
              Navigator.pop(context, _LanguageChoice(locale)),
          child: ListView(
            shrinkWrap: true,
            children: [
              RadioListTile<Locale?>(
                value: null,
                title: Text(l10n.languagePhone),
              ),
              for (final locale in AppLocalizations.supportedLocales)
                RadioListTile<Locale?>(
                  value: locale,
                  title: Text(lookupAppLocalizations(locale).languageName),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice != null) {
      await ref.read(languageProvider.notifier).select(choice.locale);
    }
  }

  /// On: the health source first, if it isn't connected yet.
  Future<void> _setReminders(
    BuildContext context,
    WidgetRef ref, {
    required bool on,
  }) async {
    if (!on) {
      await ref.read(remindersProvider.notifier).turnOff(from: 'settings');
      return;
    }
    if (!ref.read(healthConnectProvider).connected) {
      await connectHealthConnect(context, ref);
      if (!context.mounted || !ref.read(healthConnectProvider).connected) {
        return;
      }
    }
    await turnOnReminders(context, ref, from: 'settings');
  }

  Future<void> _disconnectHub(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.hubDisconnected(hubName(ref));
    await ref.read(healthConnectProvider.notifier).disconnect();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.proRestoring;
    ref.track(AnalyticsEvent.restore);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    await ref.read(proStoreProvider).restore();
  }

  void _hideRouteEnds(WidgetRef ref, {required bool hide}) {
    ref.track(AnalyticsEvent.routePrivacy, {
      'value': hide ? 'on' : 'off',
      'from': 'settings',
    });
    unawaited(ref.read(routePrivacyProvider.notifier).setHidden(hide: hide));
  }

  Future<void> _setAnalytics(WidgetRef ref, {required bool allow}) =>
      ref.read(analyticsConsentProvider.notifier).answer(allow: allow);

  Future<void> _setStravaDemo(WidgetRef ref, {required bool enabled}) =>
      ref.read(stravaDemoProvider.notifier).setEnabled(enabled: enabled);

  Future<void> _disconnect(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.stravaDisconnected;
    await ref.read(stravaConnectionProvider.notifier).disconnect();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _connect(AppLocalizations l10n, VoidCallback onPressed) => AppPill(
        label: l10n.actionConnect,
        variant: AppPillVariant.tonal,
        onPressed: onPressed,
      );
}

/// What people will see of a route, and how much of it to hide.
class _RouteHideAmount extends ConsumerWidget {
  const _RouteHideAmount({required this.privacy});

  final RoutePrivacy privacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final units = ref.watch(unitsProvider);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          RoutePicture(privacy: privacy, height: 140),
          Text(l10n.routeHidePreview, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.routeHideAmount, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SegmentedToggle<int>(
              options: [
                for (final metres in routeHideChoices)
                  (metres, routeHideDistance(context, units, metres)),
              ],
              selected: privacy.metres,
              onChanged: ref.read(routePrivacyProvider.notifier).setMetres,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps the picked locale so "phone language" (null) differs from
/// closing the sheet.
class _LanguageChoice {
  const _LanguageChoice(this.locale);

  final Locale? locale;
}
