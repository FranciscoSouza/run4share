import 'package:run4share/app/system.dart';

class FakeSystemActions implements SystemActions {
  FakeSystemActions({this.hasAppLanguageScreen = true});

  /// Android 13+ / iOS: true. Android 12 and older: false.
  bool hasAppLanguageScreen;
  int languageScreens = 0;
  final links = <Uri>[];
  int reviews = 0;
  int storeListings = 0;

  @override
  Future<bool> openAppLanguage() async {
    if (hasAppLanguageScreen) languageScreens++;
    return hasAppLanguageScreen;
  }

  @override
  Future<bool> openLink(Uri uri) async {
    links.add(uri);
    return opensLinks;
  }

  /// False: no mail app.
  bool opensLinks = true;

  final pages = <Uri>[];

  @override
  Future<void> openPage(Uri uri) async => pages.add(uri);

  @override
  Future<void> requestReview() async => reviews++;

  @override
  Future<void> openStoreListing() async => storeListings++;

  /// The home screen icon's id, and every change asked for.
  String appIconId = 'standard';
  final appIconChanges = <String>[];

  /// False: the phone refuses (no alternate icons).
  bool changesAppIcon = true;

  @override
  Future<String> appIcon() async => appIconId;

  @override
  Future<bool> setAppIcon(String id) async {
    appIconChanges.add(id);
    if (changesAppIcon) appIconId = id;
    return changesAppIcon;
  }
}
