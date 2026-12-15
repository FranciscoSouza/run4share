import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/hinge.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/features/analytics/user_properties.dart';
import 'package:run4share/features/reminders/reminders.dart';
import 'package:run4share/features/settings/language.dart';
import 'package:run4share/l10n/app_localizations.dart';

/// Root widget: light theme for browsing, language follows the device.
class App extends ConsumerWidget {
  const App({super.key, this.locale});

  /// Forces a language. Null (the default) follows the device; tests use it.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..watch(analyticsUserPropertiesProvider)
      ..watch(reminderOpenerProvider)
      ..watch(orientationsProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      locale: locale ?? ref.watch(languageProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
