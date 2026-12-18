import 'dart:typed_data';

import 'package:run4share/features/share/share_actions.dart';

class FakeShareActions implements ShareActions {
  final saved = <Uint8List>[];
  final shared = <String>[];

  /// Thrown by saveToPhotos when set.
  SaveException? failSave;

  @override
  Future<void> saveToPhotos(Uint8List png, {required String name}) async {
    if (failSave case final error?) throw error;
    saved.add(png);
  }

  final savedVideos = <String>[];

  @override
  Future<void> saveVideo(String path) async {
    if (failSave case final error?) throw error;
    savedVideos.add(path);
  }

  @override
  Future<void> shareFile(String path) async => shared.add(path);

  final texts = <String>[];

  @override
  Future<void> shareText(String text) async => texts.add(text);

  final copied = <Uint8List>[];

  /// False makes copyImage fail, like a phone that refuses.
  bool copyWorks = true;

  @override
  Future<bool> copyImage(Uint8List png) async {
    if (copyWorks) copied.add(png);
    return copyWorks;
  }

  final copiedTexts = <String>[];

  @override
  Future<void> copyText(String text) async => copiedTexts.add(text);

  final openedStrava = <String>[];

  /// False makes openStravaActivity fail, like a phone with no browser.
  bool stravaOpens = true;

  @override
  Future<bool> openStravaActivity(String stravaId) async {
    if (stravaOpens) openedStrava.add(stravaId);
    return stravaOpens;
  }
}
