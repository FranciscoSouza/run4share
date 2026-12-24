import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';

/// The version that added each item, by item ID (phase 23). An item here
/// wears a NEW tag until it's used once, or for [newForDays] after the
/// app first ran with that version (Francisco, 29 Nov 2026).
///
/// IDs: `theme:<id>`, `template:<id>`, `video:<id>`, `effect:<name>`, and
/// for extra stickers [extraNewId].
const newItemVersions = <String, String>{
  // Phase 24.
  'theme:pills': '2.0.0',
  'theme:logbook': '2.0.0',
  'theme:day-ticket': '2.0.0',
  'sticker:splits.bars': '2.0.0',
  // Phase 25: one tag for all the foods.
  'sticker:food': '2.0.0',
  // Phase 26.
  'effect:film': '2.0.0',
  'effect:duotone': '2.0.0',
  // Workout templates (Dec 2026).
  'theme:big-time': '2.0.0',
  'template:gym-hour': '2.0.0',
  'template:studio-flow': '2.0.0',
  // 24 more templates per sport (Dec 2026).
  'template:solo-sunrise': '2.0.0',
  'template:indoor-trainer': '2.0.0',
  'template:home-spin': '2.0.0',
  'template:cafe-stop': '2.0.0',
  'template:mtb-trail': '2.0.0',
  'template:speed-lane': '2.0.0',
  'template:finish-line': '2.0.0',
  'template:autumn-trail': '2.0.0',
  'template:snowy-pass': '2.0.0',
  'template:coastal-cliffs': '2.0.0',
  'template:jungle-trek': '2.0.0',
  'template:desert-canyon': '2.0.0',
  'template:base-camp': '2.0.0',
  'template:trail-race': '2.0.0',
  'template:spring-lake': '2.0.0',
  'template:garden-stroll': '2.0.0',
  'template:city-walk': '2.0.0',
  'template:treadmill-walk': '2.0.0',
  'template:sunset-beach': '2.0.0',
  'template:crossfit-wod': '2.0.0',
  'template:kettlebell': '2.0.0',
  'template:hyrox': '2.0.0',
  'template:iron-gym': '2.0.0',
  'template:cardio-room': '2.0.0',
  // Video templates (phase 30b). Their own version, so the 30 days start
  // with them.
  'video:own': '2.1.0',
  'video:motion': '2.1.0',
  'tool:motion': '2.1.0',
  'tool:surface': '2.1.0',
  'tool:depth': '2.1.0',
  'video:above-the-clouds': '2.1.0',
  'video:lift-off': '2.1.0',
  'video:road-to-the-summit': '2.1.0',
  'video:in-bloom': '2.1.0',
  'video:city-lights': '2.1.0',
  'video:open-road': '2.1.0',
  'video:tide-line': '2.1.0',
  'video:race-morning': '2.1.0',
  'video:rio-sunrise': '2.1.0',
  'video:along-the-thames': '2.1.0',
  'video:first-snow': '2.1.0',
  'video:sunflower-sun': '2.1.0',
  'video:big-air': '2.1.0',
  'video:golden-lanes': '2.1.0',
  'video:night-beam': '2.1.0',
  'video:velodrome': '2.1.0',
  'video:tulip-fields': '2.1.0',
  'video:leaf-fall': '2.1.0',
  'video:waterfall': '2.1.0',
  'video:northern-lights': '2.1.0',
  'video:snowline': '2.1.0',
  'video:umbrella-street': '2.1.0',
  'video:summer-pier': '2.1.0',
  'video:lavender-sunset': '2.1.0',
  'video:kettle-swing': '2.1.0',
  'video:eight-stations': '2.1.0',
  'video:round-one': '2.1.0',
  'video:battle-ropes': '2.1.0',
  'video:neon-gym': '2.1.0',
  // Pets and gear (phase 34). 2.1.0's tags shipped in 2.0.0 (4), so these
  // have their own version: their 30 days start with them.
  'template:good-dog': '2.2.0',
  'template:cat-nap': '2.2.0',
  'template:hidden-lion': '2.2.0',
  'template:muddy-paws': '2.2.0',
  'template:race-kit': '2.2.0',
  'template:gel-wall': '2.2.0',
  'template:heavy-metal': '2.2.0',
  'video:map': '2.2.0',
  'video:fetch': '2.2.0',
  'video:on-top': '2.2.0',
  'video:king': '2.2.0',
  'video:loud': '2.2.0',
  'video:cap-on': '2.2.0',
  'video:gel-boost': '2.2.0',
  // Share › Add to Strava (phase 40).
  'share:strava': '2.4.0',
  // Pilates (21 Dec 2026): a new label, so their 30 days start with them.
  'template:reformer-light': '2.6.0',
  'template:mat-and-ring': '2.6.0',
  'template:the-hundred': '2.6.0',
  'template:prop-wall': '2.6.0',
  'video:carriage-glide': '2.6.0',
  'video:hundred-breaths': '2.6.0',
  // Own text (phase 41) and the new activity stickers beside it.
  'sticker:text': '2.6.0',
  'sticker:calories': '2.6.0',
  'sticker:weekday': '2.6.0',
  // Phase 45.
  'video:recap': '2.7.0',
};

/// How long an unused item stays NEW.
const newForDays = 30;

String themeNewId(String themeId) => 'theme:$themeId';

String templateNewId(String templateId) => 'template:$templateId';

/// "Use your own video".
const ownVideoNewId = 'video:own';

/// The map video.
const mapVideoNewId = 'video:map';

/// Motion on the user's own video.
const videoMotionNewId = 'video:motion';

/// Motion in the editor: photos that move.
const editorMotionNewId = 'tool:motion';

/// Surface, on any sticker.
const surfaceNewId = 'tool:surface';

/// Depth, on the user's own photos.
const depthNewId = 'tool:depth';

/// Share › Add to Strava.
const stravaShareNewId = 'share:strava';

String videoNewId(String templateId) => 'video:$templateId';

String effectNewId(PhotoEffect effect) => 'effect:${effect.name}';

/// Route styles, stamps and splits styles are told apart; one ID covers
/// all labels, all phrases, and so on.
String extraNewId(ExtraKind kind, String value) => switch (kind) {
      ExtraKind.route ||
      ExtraKind.stamp ||
      ExtraKind.splits when value.isNotEmpty =>
        'sticker:${kind.name}.$value',
      _ => 'sticker:${kind.name}',
    };

/// Which toolbar tool holds an extra sticker kind.
bool isDataSticker(ExtraKind kind) => switch (kind) {
      ExtraKind.label ||
      ExtraKind.time ||
      ExtraKind.phrase ||
      ExtraKind.stamp ||
      ExtraKind.text ||
      ExtraKind.calories ||
      ExtraKind.weekday =>
        false,
      _ => true,
    };

/// The catalogue in use; tests put their own items here.
final newItemCatalogueProvider =
    Provider<Map<String, String>>((ref) => newItemVersions);

/// Preference holding [NewItemsRecord] as JSON.
const newItemsPreference = 'new.items';

/// When each version was first run, and which new items were used.
class NewItemsRecord {
  const NewItemsRecord({this.since = const {}, this.used = const {}});

  factory NewItemsRecord.parse(String? json) {
    final Object? map;
    try {
      map = json == null ? null : jsonDecode(json);
    } on FormatException {
      return const NewItemsRecord();
    }
    if (map is! Map<String, dynamic>) return const NewItemsRecord();
    final since = map['since'];
    final used = map['used'];
    return NewItemsRecord(
      since: {
        if (since is Map<String, dynamic>)
          for (final MapEntry(:key, :value) in since.entries)
            if (DateTime.tryParse('$value') case final date?) key: date,
      },
      used: {if (used is List<dynamic>) ...used.map((e) => '$e')},
    );
  }

  /// Version → first time the app ran with items of that version.
  final Map<String, DateTime> since;
  final Set<String> used;

  String toJson() => jsonEncode({
        'since': {
          for (final MapEntry(:key, :value) in since.entries)
            key: value.toUtc().toIso8601String(),
        },
        'used': used.toList()..sort(),
      });
}

/// Read in `main()` before the first frame.
final newItemsAtLaunchProvider =
    Provider<NewItemsRecord>((ref) => const NewItemsRecord());

final newItemsProvider =
    NotifierProvider<NewItems, NewItemsRecord>(NewItems.new);

/// Which items wear a NEW tag, and marking them used.
class NewItems extends Notifier<NewItemsRecord> {
  /// Seen this run, so `new_badge_seen` counts each tag once per launch.
  final _seen = <String>{};

  @override
  NewItemsRecord build() {
    final record = ref.read(newItemsAtLaunchProvider);
    final now = ref.read(clockProvider)();
    final versions = ref.read(newItemCatalogueProvider).values.toSet();
    final missing = versions.difference(record.since.keys.toSet());
    if (missing.isEmpty) return record;
    // The clock starts the first time this version runs.
    final started = NewItemsRecord(
      since: {...record.since, for (final v in missing) v: now},
      used: record.used,
    );
    unawaited(_save(started));
    return started;
  }

  bool isNew(String itemId) {
    final version = ref.read(newItemCatalogueProvider)[itemId];
    if (version == null || state.used.contains(itemId)) return false;
    final since = state.since[version];
    if (since == null) return false;
    return ref.read(clockProvider)().difference(since).inDays < newForDays;
  }

  /// Whether any item whose ID passes [test] is NEW (a toolbar tool).
  bool anyNew(bool Function(String itemId) test) =>
      ref.read(newItemCatalogueProvider).keys.where(test).any(isNew);

  /// A NEW tag was shown for [itemId].
  void seen(String itemId) {
    if (_seen.add(itemId)) {
      ref.track(AnalyticsEvent.newBadgeSeen, {'item_id': itemId});
    }
  }

  /// [itemId] was used: its tag goes. Only items that were NEW count.
  void used(String itemId) {
    if (!isNew(itemId)) return;
    ref.track(AnalyticsEvent.newItemUsed, {'item_id': itemId});
    state = NewItemsRecord(since: state.since, used: {...state.used, itemId});
    unawaited(_save(state));
  }

  Future<void> _save(NewItemsRecord record) => ref
      .read(appDatabaseProvider)
      .writePreference(newItemsPreference, record.toJson());
}
