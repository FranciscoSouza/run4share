import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/system.dart';

/// Custom app icons (Pro). The default is free; the others need Pro.
///
/// The names are the ids the phone knows: iOS icon sets `AppIcon-<Id>`
/// and Android launcher aliases `Icon<Id>`, made by
/// `tool/icon/app_icons.py`. Keep the three lists in step.
enum AppIconStyle {
  standard,
  white,
  black,
  mono,
  neon,
  brasil,
  run,
  ride,
  hike,
  workout,
  medal,
  trophy;

  bool get needsPro => this != standard;

  /// The picture shown in the picker.
  String get preview => 'assets/app_icons/$name.png';

  static AppIconStyle fromId(String? id) => values.firstWhere(
        (style) => style.name == id,
        orElse: () => standard,
      );
}

/// The icon on the home screen, as the phone reports it.
final appIconProvider = AsyncNotifierProvider<AppIconNotifier, AppIconStyle>(
  AppIconNotifier.new,
);

class AppIconNotifier extends AsyncNotifier<AppIconStyle> {
  @override
  Future<AppIconStyle> build() async =>
      AppIconStyle.fromId(await ref.read(systemActionsProvider).appIcon());

  /// False when the phone refused; the icon stays as it was.
  Future<bool> choose(AppIconStyle style) async {
    final changed =
        await ref.read(systemActionsProvider).setAppIcon(style.name);
    if (changed) state = AsyncData(style);
    return changed;
  }
}
