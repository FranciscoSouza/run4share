import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/food.dart';

/// What's free without Pro (v2, phase 23, Francisco 29 Nov 2026): the
/// automatic labels (Record, Long run, Race day, Sub-X), the route in
/// its neon style, Black & White, and (phase 25) calories as bananas or
/// burgers. Every other extra sticker and photo effect is Pro, and so is a
/// route's frame (phase 39; see `ExtraSticker.framed`).
bool extraIsFree(ExtraKind kind, String value) => switch (kind) {
      ExtraKind.label => true,
      // People's own text and all its styling (Francisco, 21 Dec 2026).
      ExtraKind.text => true,
      ExtraKind.route => value == RouteStyle.neon.name,
      ExtraKind.food => Food.values.asNameMap()[value]?.free ?? false,
      _ => false,
    };

/// No effect, or Black & White.
bool effectIsFree(PhotoEffect effect) =>
    effect == PhotoEffect.none || effect == PhotoEffect.blackWhite;
