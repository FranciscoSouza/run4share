import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/data/database.dart';

/// The release the "What's new" card is about. To show a card again, change
/// this and the card's texts together.
const whatsNewVersion = '2.2.0';

/// Preference: the last [whatsNewVersion] that was closed, or that a new
/// user started with.
const whatsNewPreference = 'news.seen';

/// Whether the card should show: an update, and not closed yet. New users
/// get the introduction instead (Francisco, 10 Dec 2026).
bool showWhatsNew({required bool onboardingDone, required String? seen}) =>
    onboardingDone && seen != whatsNewVersion;

/// Read in `main()` before the first frame.
final whatsNewAtLaunchProvider = Provider<bool>((ref) => false);

final whatsNewProvider =
    NotifierProvider<WhatsNewNotifier, bool>(WhatsNewNotifier.new);

class WhatsNewNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(whatsNewAtLaunchProvider);

  /// Closed or used: it doesn't come back.
  Future<void> close() async {
    state = false;
    await ref
        .read(appDatabaseProvider)
        .writePreference(whatsNewPreference, whatsNewVersion);
  }
}
