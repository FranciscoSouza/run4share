import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';

/// What's free without Pro (v2, phase 23, Francisco 29 Nov 2026): the
/// automatic labels (Record, Long run, Race day, Sub-X), the route in
/// its neon style, and Black & White. Every other extra sticker and
/// photo effect is Pro.
bool extraIsFree(ExtraKind kind, String value) => switch (kind) {
      ExtraKind.label => true,
      ExtraKind.route => value == RouteStyle.neon.name,
      _ => false,
    };

/// No effect, or Black & White.
bool effectIsFree(PhotoEffect effect) =>
    effect == PhotoEffect.none || effect == PhotoEffect.blackWhite;
