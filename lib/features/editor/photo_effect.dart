import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/l10n/l10n.dart';

/// What each effect is called.
String photoEffectName(AppLocalizations l10n, PhotoEffect effect) =>
    switch (effect) {
      PhotoEffect.none => l10n.effectNone,
      PhotoEffect.blackWhite => l10n.effectBlackWhite,
      PhotoEffect.highContrast => l10n.effectHighContrast,
      PhotoEffect.film => l10n.effectFilm,
      PhotoEffect.duotone => l10n.effectDuotone,
    };

/// The colour matrix for [effect]; null for none.
ColorFilter? photoEffectFilter(PhotoEffect effect) => switch (effect) {
      PhotoEffect.none => null,
      PhotoEffect.blackWhite => const ColorFilter.matrix(_blackWhite),
      PhotoEffect.highContrast => ColorFilter.matrix(_highContrast),
      PhotoEffect.film => ColorFilter.matrix(_film),
      PhotoEffect.duotone => ColorFilter.matrix(_duotone),
    };

/// What Colour pop does to the photo round the person.
PhotoEffect popEffect(PhotoEffect effect) =>
    effect == PhotoEffect.none ? PhotoEffect.blackWhite : effect;

/// Applies [effect] to [child] (the photo); nothing for none.
Widget withPhotoEffect(PhotoEffect effect, Widget child) =>
    switch (photoEffectFilter(effect)) {
      final filter? => ColorFiltered(colorFilter: filter, child: child),
      null => child,
    };

/// Rec. 709 luminance, the same for each channel.
const _blackWhite = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Contrast 1.35 around mid-grey, then saturation 1.15: punchier colour
/// and deeper shadows without clipping most photos.
final List<double> _highContrast = () {
  const contrast = 1.35;
  const saturation = 1.15;
  const offset = 128 * (1 - contrast);
  // Saturation matrix (luminance-preserving) times the contrast scale.
  const r = 0.2126 * (1 - saturation);
  const g = 0.7152 * (1 - saturation);
  const b = 0.0722 * (1 - saturation);
  final s = [
    [r + saturation, g, b],
    [r, g + saturation, b],
    [r, g, b + saturation],
  ];
  return <double>[
    for (final row in s) ...[
      for (final v in row) v * contrast,
      0,
      offset,
    ],
    0,
    0,
    0,
    1,
    0,
  ];
}();

/// Film: saturation 0.8, blacks lifted (nothing darker than about 8 %),
/// highlights eased off, and a warm cast. The faded analogue look.
final List<double> _film = () {
  const saturation = 0.8;
  const range = 0.86;
  const lift = 20.0;
  // Per channel: a little more red, a little less blue.
  const gain = [1.04, 1.0, 0.94];
  const warmth = [12.0, 4.0, -6.0];
  const r = 0.2126 * (1 - saturation);
  const g = 0.7152 * (1 - saturation);
  const b = 0.0722 * (1 - saturation);
  const s = [
    [r + saturation, g, b],
    [r, g + saturation, b],
    [r, g, b + saturation],
  ];
  return <double>[
    for (var c = 0; c < 3; c++) ...[
      for (final v in s[c]) v * range * gain[c],
      0,
      lift + warmth[c],
    ],
    0,
    0,
    0,
    1,
    0,
  ];
}();

/// Duotone: the photo's brightness mapped from deep navy (shadows) to a
/// light tint of the brand blue (highlights). On-brand, and white
/// stickers stay readable on it.
final List<double> _duotone = () {
  const dark = [10.0, 27.0, 56.0]; // #0A1B38
  const light = [196.0, 228.0, 247.0]; // #C4E4F7
  const luminance = [0.2126, 0.7152, 0.0722];
  return <double>[
    for (var c = 0; c < 3; c++) ...[
      for (final w in luminance) w * (light[c] - dark[c]) / 255,
      0,
      dark[c],
    ],
    0,
    0,
    0,
    1,
    0,
  ];
}();
