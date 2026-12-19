import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/creations/creation_detail_screen.dart';
import 'package:run4share/features/creations/creations_screen.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/home/home_screen.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/share/saved_screen.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/share/share_screen.dart';
import 'package:run4share/features/share/strava_steps_sheet.dart';
import 'package:run4share/features/strava/strava_models.dart';
import 'package:run4share/shared/widgets/logo.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../strava/fakes.dart';
import 'fake_share_actions.dart';

void main() {
  late AppDatabase db;
  late FakeShareActions share;
  late FakePhotoLibrary photos;
  late ProviderContainer container;
  late int activityId;

  Future<List<Creation>> creations(WidgetTester tester) async =>
      (await tester.runAsync(
        () => container.read(creationRepositoryProvider).watchAll().first,
      ))!;

  late FakeAnalytics analytics;

  /// [consent] null: analytics never answered, so the first save asks.
  /// [strava]: the activity comes from Strava (ID 4242), not typed in.
  Future<void> pump(
    WidgetTester tester, {
    bool? consent = false,
    bool strava = false,
  }) async {
    db = testDatabase();
    analytics = FakeAnalytics();
    share = FakeShareActions();
    photos = FakePhotoLibrary();
    await tester.runAsync(() async {
      if (strava) {
        final repo = ActivityRepository(db);
        await repo.upsertStrava([
          StravaActivity(
            id: 4242,
            name: 'Morning Run 🌅 along the canal with the club',
            sportType: 'Run',
            startDate: DateTime.utc(2026, 11, 12, 7, 2),
            startDateLocal: DateTime.utc(2026, 11, 12, 7, 2),
            distance: 5020,
            movingTime: 1994,
          ),
        ]);
        activityId = (await repo.bySourceId(ActivitySource.strava, '4242'))!.id;
        return;
      }
      activityId = await ActivityRepository(db).saveManual(
        name: 'Lunch Run',
        sportType: 'Run',
        startLocal: DateTime.utc(2026, 11, 12, 12, 31),
        movingTime: 1994,
        distance: 5020,
      );
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(
          db: db,
          share: share,
          folder: Directory.systemTemp.createTempSync('creations'),
          analytics: analytics,
          analyticsConsent: consent,
        ),
        clockProvider.overrideWithValue(() => testNow),
        photoLibraryProvider.overrideWithValue(photos),
      ],
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
  }

  Future<void> openShare(WidgetTester tester) async {
    container.read(creationDraftProvider.notifier).set(
          CreationDraft(
            activityId: activityId,
            photoId: 'photo-0',
            format: ShareFormat.feed,
            crop: const Rect.fromLTWH(0.1, 0, 0.8, 1),
            themeId: 'inline-top',
            sticker: const StickerPlacement(center: Offset(0.5, 0.72)),
          ),
        );
    unawaited(container.read(routerProvider).push(AppRoutes.editor));
    await settle(tester, rounds: 15);
    await tester.tap(find.text('Share'));
    await settle(tester, rounds: 15);
    expect(find.byType(ShareScreen), findsOneWidget);
  }

  testWidgets('save to Photos: 1080-wide image, kept once in My Creations', (
    tester,
  ) async {
    await pump(tester);
    await openShare(tester);

    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 20);

    expect(share.saved, hasLength(1));
    expect(find.byType(SavedScreen), findsOneWidget);
    expect(find.text('Saved to Photos'), findsOneWidget);
    var saved = await creations(tester);
    expect(saved.single.width, exportWidth);
    expect(saved.single.height, 1350);
    expect(saved.single.stickerOnly, isFalse);

    // Sharing the same image afterwards doesn't add it again. (Saved has
    // no back button; Android's back gesture pops it.)
    container.read(routerProvider).pop();
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('More'));
    await settle(tester, rounds: 20);
    expect(share.shared, hasLength(1));
    expect(find.text('Also kept in My Creations'), findsOneWidget);
    saved = await creations(tester);
    expect(saved, hasLength(1));
    expect(share.shared.single, endsWith(saved.single.fileName));
  });

  testWidgets('sticker only is a separate, transparent creation', (
    tester,
  ) async {
    await pump(tester);
    await openShare(tester);

    await tester.tap(find.text('Sticker only'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Instagram Stories'));
    await settle(tester, rounds: 20);

    final saved = await creations(tester);
    expect(saved.single.stickerOnly, isTrue);
    expect(saved.single.width, exportWidth);
    expect(saved.single.height, lessThan(saved.single.width));
  });

  testWidgets('Instagram Stories copies #run4share first; More does not', (
    tester,
  ) async {
    await pump(tester);
    await openShare(tester);

    await tester.tap(find.bySemanticsLabel('Instagram Stories'));
    await settle(tester, rounds: 20);
    expect(share.copiedTexts, ['#run4share']);
    expect(share.shared, hasLength(1));
    expect(
      find.text('#run4share copied: paste it into your story'),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('More'));
    await settle(tester, rounds: 20);
    expect(share.copiedTexts, hasLength(1), reason: 'More: no hashtag');
    expect(share.shared, hasLength(2));
  });

  testWidgets('sticker only can be copied, to paste into a story', (
    tester,
  ) async {
    await pump(tester);
    await openShare(tester);
    expect(find.text('Copy'), findsNothing, reason: 'full image: no copy');

    await tester.tap(find.text('Sticker only'));
    await settle(tester);
    await tester.tap(find.text('Copy'));
    await settle(tester, rounds: 20);
    expect(share.copied, hasLength(1));
    expect(
      find.text('Sticker copied. Paste it into your story.'),
      findsOneWidget,
    );
    // Copying is an export like the others: kept in My Creations, once.
    expect((await creations(tester)).single.stickerOnly, isTrue);
  });

  testWidgets('copy refused by the phone: says so', (tester) async {
    await pump(tester);
    share.copyWorks = false;
    await openShare(tester);
    await tester.tap(find.text('Sticker only'));
    await settle(tester);
    await tester.tap(find.text('Copy'));
    await settle(tester, rounds: 20);
    expect(find.text("Couldn't copy the sticker."), findsOneWidget);
  });

  testWidgets('no permission for Photos: says so, stays on Share', (
    tester,
  ) async {
    await pump(tester);
    share.failSave = const SaveException(SaveFailure.noAccess);
    await openShare(tester);

    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 20);

    expect(
      find.text('run4share needs permission to save to Photos.'),
      findsOneWidget,
    );
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('Remove watermark opens Pro; with Pro it is gone', (
    tester,
  ) async {
    await pump(tester);
    await openShare(tester);
    expect(find.byType(AppLogo), findsOneWidget, reason: 'watermark');

    await tester.tap(find.text('Remove watermark'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);

    await container.read(proPurchasedProvider.notifier).unlock();
    await settle(tester);
    expect(find.text('Watermark removed'), findsOneWidget);
    expect(find.byType(AppLogo), findsNothing);
  });

  testWidgets('My Creations: open, share again, edit, delete', (
    tester,
  ) async {
    await pump(tester);
    await openShare(tester);
    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 20);
    await tester.tap(find.text('View My Creations'));
    // Let the Saved screen's exit transition finish.
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    expect(find.byType(CreationsScreen), findsOneWidget);
    expect(find.text('1 creation'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Lunch Run, Today'));
    await settle(tester);
    expect(find.byType(CreationDetailScreen), findsOneWidget);

    await tester.tap(find.text('Share again'));
    await settle(tester);
    expect(share.shared, hasLength(1));

    // Edit reopens the editor with the saved settings.
    await tester.tap(find.text('Edit'));
    await settle(tester, rounds: 15);
    expect(find.byType(EditorScreen), findsOneWidget);
    final draft = container.read(creationDraftProvider)!;
    expect(draft.format, ShareFormat.feed);
    expect(draft.themeId, 'inline-top');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    // Without the original photo, Edit explains instead.
    photos.missing.add('photo-0');
    await tester.tap(find.text('Edit'));
    await settle(tester);
    expect(
      find.text('The original photo is no longer on this phone.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    expect(find.text('Delete this image?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    expect(await creations(tester), isEmpty);
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('the first saved image asks about analytics, once', (
    tester,
  ) async {
    await pump(tester, consent: null);
    await openShare(tester);
    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 30);

    expect(find.text('Help improve run4share?'), findsOneWidget);
    expect(analytics.enabled, isNull, reason: 'nothing before an answer');
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(find.text('Help improve run4share?'), findsNothing);
    expect(analytics.enabled, isTrue);
    expect(
      await tester.runAsync(
        () => db.readPreference(analyticsConsentPreference),
      ),
      'true',
    );
  });

  testWidgets('swiped away: stays off and is not asked again', (
    tester,
  ) async {
    await pump(tester, consent: null);
    await openShare(tester);
    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 30);
    expect(find.text('Help improve run4share?'), findsOneWidget);
    // Tap outside the sheet.
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);
    expect(find.text('Help improve run4share?'), findsNothing);
    expect(analytics.enabled, isNull);
    expect(
      await tester.runAsync(() => db.readPreference('analytics.asked')),
      'true',
    );

    await tester.tap(find.text('Create another'));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    await openShare(tester);
    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 30);
    expect(find.byType(SavedScreen), findsOneWidget);
    expect(find.text('Help improve run4share?'), findsNothing);
  });

  testWidgets('the third saved image asks for a rating', (tester) async {
    await pump(tester);
    await tester.runAsync(() => db.writePreference('rate.saves', '2'));
    await openShare(tester);
    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 30);

    expect(find.text('Enjoying run4share?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(find.text('Enjoying run4share?'), findsNothing);
    expect(
      await tester.runAsync(() => db.readPreference('rate.notNow')),
      '1',
    );
  });

  testWidgets('Saved: Create another goes home', (tester) async {
    await pump(tester);
    await openShare(tester);
    await tester.tap(find.bySemanticsLabel('Save to Photos'));
    await settle(tester, rounds: 20);
    await tester.tap(find.text('Create another'));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.byType(SavedScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(container.read(creationDraftProvider), isNull);
  });

  group('Add to Strava (phase 40)', () {
    // Made inside a test: semantics are off while the file loads.
    Finder addToStrava() => find.bySemanticsLabel('Add to Strava');
    const opening = 'Saved to Photos. Opening Morning Run 🌅 along the canal '
        'with the club in Strava…';

    testWidgets('not for an activity typed in', (tester) async {
      await pump(tester);
      await openShare(tester);
      expect(addToStrava(), findsNothing);
    });

    testWidgets('for a Strava activity, but not for the sticker alone', (
      tester,
    ) async {
      await pump(tester, strava: true);
      await openShare(tester);
      expect(addToStrava(), findsOneWidget);
      await tester.tap(find.text('Sticker only'));
      await settle(tester);
      expect(addToStrava(), findsNothing);
    });

    testWidgets('saves, shows the steps until hidden, opens the activity', (
      tester,
    ) async {
      await pump(tester, strava: true, consent: true);
      await openShare(tester);

      await tester.tap(addToStrava());
      await settle(tester, rounds: 20);
      expect(share.saved, hasLength(1));
      expect(find.text('Add it to your Strava activity'), findsOneWidget);
      // The long name with an emoji is in the text, not on the button.
      expect(find.textContaining('along the canal'), findsOneWidget);

      // Not now: saved, nothing opened, the steps come back next time.
      await tester.tap(find.text('Not now'));
      await settle(tester);
      expect(share.openedStrava, isEmpty);

      await tester.tap(addToStrava());
      await settle(tester, rounds: 20);
      await tester.tap(find.text("Don't show these steps again"));
      await settle(tester);
      await tester.tap(find.text('Open in Strava'));
      await settle(tester);
      expect(share.openedStrava, ['4242']);
      expect(
        await tester.runAsync(
          () => db.readPreference(stravaStepsHiddenPreference),
        ),
        'true',
      );

      // Hidden: straight to Strava, with a line saying so.
      await tester.tap(addToStrava());
      await settle(tester, rounds: 20);
      expect(find.text('Add it to your Strava activity'), findsNothing);
      expect(find.text(opening), findsOneWidget);
      expect(share.openedStrava, ['4242', '4242']);
      // Kept in My Creations once, however often it's sent.
      expect(await creations(tester), hasLength(1));
      expect(
        analytics.events.where((e) => e.$1 == AnalyticsEvent.export).map(
              (e) => e.$2['action'],
            ),
        everyElement('strava'),
      );
    });

    testWidgets("Strava won't open: says so", (tester) async {
      await pump(tester, strava: true);
      share.stravaOpens = false;
      await tester.runAsync(
        () => db.writePreference(stravaStepsHiddenPreference, 'true'),
      );
      await openShare(tester);
      await tester.tap(addToStrava());
      await settle(tester, rounds: 20);
      expect(find.text("Couldn't open Strava."), findsOneWidget);
      expect(share.saved, hasLength(1), reason: 'still in Photos');
    });
  });
}
