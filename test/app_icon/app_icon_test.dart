import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/app_icon/app_icon.dart';
import 'package:run4share/features/app_icon/app_icon_screen.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/settings/settings_screen.dart';

import '../helpers/fake_system_actions.dart';
import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;

void main() {
  late FakeSystemActions system;

  Future<void> openAppIcons(
    WidgetTester tester, {
    bool pro = false,
    String icon = 'standard',
  }) async {
    system = FakeSystemActions()..appIconId = icon;
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(system: system),
        proAtLaunchProvider.overrideWithValue(pro),
      ],
    );
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    final row = find.text('App icon');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(row);
    await settle(tester);
    expect(find.byType(AppIconScreen), findsOneWidget);
  }

  test('one preview per icon, and only the default is free', () {
    expect(AppIconStyle.values, hasLength(12));
    expect(
      AppIconStyle.values.where((s) => !s.needsPro),
      [AppIconStyle.standard],
    );
    expect(AppIconStyle.fromId('neon'), AppIconStyle.neon);
    expect(AppIconStyle.fromId('gone'), AppIconStyle.standard);
  });

  testWidgets('without Pro a Pro icon opens Pro and changes nothing', (
    tester,
  ) async {
    await openAppIcons(tester);
    expect(find.text('11 more icons with Pro'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Run'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
    expect(system.appIconChanges, isEmpty);
  });

  testWidgets('with Pro a tap changes the home screen icon', (tester) async {
    await openAppIcons(tester, pro: true);
    expect(find.text('11 more icons with Pro'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Black'));
    await settle(tester);
    expect(system.appIconChanges, ['black']);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.text('Black'),
      ),
      findsOneWidget,
      reason: 'Settings row',
    );
  });

  testWidgets('a refused change says so', (tester) async {
    await openAppIcons(tester, pro: true, icon: 'run');
    system.changesAppIcon = false;
    await tester.tap(find.bySemanticsLabel('Default'));
    await settle(tester);
    expect(find.text("Couldn't change the icon. Try again."), findsOneWidget);
  });
}
