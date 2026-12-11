import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app_info.dart';
import 'package:run4share/app/links.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/invite/invite_screen.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/settings_screen.dart';

import '../helpers/fake_system_actions.dart';
import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../share/fake_share_actions.dart';

void main() {
  late FakeSystemActions system;
  late FakeShareActions share;

  Future<void> openSettings(
    WidgetTester tester, {
    bool hasAppLanguageScreen = true,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    system = FakeSystemActions(hasAppLanguageScreen: hasAppLanguageScreen);
    share = FakeShareActions();
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(system: system, share: share),
        platformProvider.overrideWithValue(platform),
      ],
    );
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
  }

  Future<void> tapRow(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(
      find.text(title),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text(title));
    await settle(tester);
    await tester.tap(find.text(title));
    await settle(tester);
  }

  testWidgets("Language opens the phone's per-app language screen", (
    tester,
  ) async {
    await openSettings(tester);
    await tapRow(tester, 'Language');
    expect(system.languageScreens, 1);
    expect(find.text('Phone language'), findsNothing);
  });

  testWidgets('older Android: in-app list, and the app switches language', (
    tester,
  ) async {
    await openSettings(tester, hasAppLanguageScreen: false);
    await tapRow(tester, 'Language');
    expect(find.text('Phone language'), findsOneWidget);

    await tester.tap(find.text('Português'));
    await settle(tester);
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Português'), findsOneWidget, reason: 'row subtitle');

    await tapRow(tester, 'Idioma');
    await tester.tap(find.text('Idioma do celular'));
    await settle(tester);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('route privacy: off at first, the switch and how much', (
    tester,
  ) async {
    await openSettings(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(routePrivacyProvider).hide, isFalse);
    expect(find.text('Medium'), findsNothing);

    await tapRow(tester, 'Hide route start and end');
    expect(container.read(routePrivacyProvider).hide, isTrue);
    expect(container.read(routePrivacyProvider).cut, RouteCut.medium);
    expect(find.textContaining('where you live'), findsOneWidget);

    await tapRow(tester, 'Large');
    final choice = container.read(routePrivacyProvider);
    expect(choice.cut, RouteCut.large);
    final saved = await tester.runAsync(
      () => container
          .read(appDatabaseProvider)
          .readPreference(routePrivacyPreference),
    );
    expect(RoutePrivacy.parse(saved), choice);
  });

  testWidgets('Contact us: an email, or the address copied', (tester) async {
    await openSettings(tester);
    await tapRow(tester, 'Contact us');
    final mail = system.links.single;
    expect(mail.scheme, 'mailto');
    expect(mail.path, 'run4share.app@gmail.com');
    expect(mail.toString(), isNot(contains('+')));
    expect(mail.queryParameters['subject'], 'run4share feedback');
    expect(
      mail.queryParameters['body'],
      endsWith('run4share ${AppInfo.version}, Android'),
    );
    expect(find.textContaining('copied'), findsNothing);

    system.opensLinks = false;
    await tapRow(tester, 'Contact us');
    expect(find.text('run4share.app@gmail.com copied'), findsOneWidget);
  });

  testWidgets('Rate, Privacy policy', (tester) async {
    await openSettings(tester);
    await tapRow(tester, 'Privacy policy');
    // In an in-app browser tab, at the public GitHub Pages address.
    expect(system.pages, [AppLinks.privacyPolicy]);
    expect(
      AppLinks.privacyPolicy.toString(),
      'https://franciscosouza.github.io/run4share/privacy/',
    );
    await tapRow(tester, 'Rate run4share');
    expect(system.storeListings, 1);
  });

  testWidgets('Invite a friend: copy and share the link', (tester) async {
    await openSettings(tester);
    final clipboard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await tapRow(tester, 'Invite a friend');
    expect(find.byType(InviteScreen), findsOneWidget);
    expect(find.text('Bring a training partner'), findsOneWidget);

    await tester.tap(find.text(AppLinks.playStore.toString()));
    await settle(tester);
    expect(clipboard, [AppLinks.playStore.toString()]);
    expect(find.text('Link copied'), findsOneWidget);
    // It switches back to the link after two seconds.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text(AppLinks.playStore.toString()), findsOneWidget);

    await tester.tap(find.text('Share invite link'));
    await settle(tester);
    expect(share.texts.single, contains(AppLinks.playStore.toString()));
    expect(share.texts.single, startsWith('I use run4share'));
  });

  testWidgets('iPhone: the App Store, never Google Play', (tester) async {
    await openSettings(tester, platform: TargetPlatform.iOS);
    await tester.scrollUntilVisible(
      find.text('Rate run4share'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.text('On the App Store'), findsOneWidget);

    await tapRow(tester, 'Rate run4share');
    expect(system.storeListings, 1);
    await tapRow(tester, 'Invite a friend');
    expect(
      find.text('https://apps.apple.com/app/id6840551673'),
      findsOneWidget,
    );
  });
}
