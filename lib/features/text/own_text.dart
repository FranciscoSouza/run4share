import 'package:flutter/services.dart';
import 'package:run4share/app/material.dart';

// People's own text (phase 41, Francisco 21 Dec 2026): typed words with a
// font, size, colour, alignment, letter case, pill and shadow. All free.

/// Up to 60 characters on up to 3 lines (Francisco).
const ownTextMaxLength = 60;
const ownTextMaxLines = 3;

/// The seven fonts, in the order the editor offers them.
enum TextFont {
  barlow('BarlowCondensed', FontWeight.w800, italic: true),
  inter('Inter', FontWeight.w700),
  playfair('PlayfairDisplay', FontWeight.w700, italic: true),
  caveat('Caveat', FontWeight.w700),
  archivo('ArchivoBlack', FontWeight.w400),
  mono('DMMono', FontWeight.w500),
  pacifico('Pacifico', FontWeight.w400);

  const TextFont(this.family, this.weight, {this.italic = false});

  final String family;
  final FontWeight weight;
  final bool italic;

  TextStyle get style => TextStyle(
        fontFamily: family,
        fontWeight: weight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      );
}

/// The swatches: white, near black, brand blue, guide blue, yellow, coral
/// and green. The picker can make any other.
const textColours = <Color>[
  Color(0xFFFFFFFF),
  Color(0xFF14120F),
  Color(0xFF0077BD),
  Color(0xFF4CC9FF),
  Color(0xFFFFC93C),
  Color(0xFFF0655C),
  Color(0xFF4FC47F),
];

/// How a person's text looks. Sizes are canvas units (1080 wide).
@immutable
class TextLook {
  const TextLook({
    this.font = TextFont.barlow,
    this.size = defaultSize,
    this.colour = const Color(0xFFFFFFFF),
    this.align = TextAlign.center,
    this.upper = false,
    this.pill = false,
    this.shadow = true,
  });

  factory TextLook.fromJson(Object? json) {
    if (json is! Map) return const TextLook();
    return TextLook(
      font: TextFont.values.asNameMap()[json['font']] ?? TextFont.barlow,
      size: switch (json['size']) {
        final num v => v.toDouble().clamp(minSize, maxSize),
        _ => defaultSize,
      },
      colour: switch (json['colour']) {
        final int v => Color(v),
        _ => const Color(0xFFFFFFFF),
      },
      align: switch (json['align']) {
        'left' => TextAlign.left,
        'right' => TextAlign.right,
        _ => TextAlign.center,
      },
      upper: json['upper'] == true,
      pill: json['pill'] == true,
      shadow: json['shadow'] != false,
    );
  }

  static const double minSize = 48;
  static const double maxSize = 240;
  static const double defaultSize = 110;

  final TextFont font;
  final double size;
  final Color colour;

  /// Left, centre or right.
  final TextAlign align;

  /// Capitals: shown in capitals whatever was typed.
  final bool upper;

  /// A rounded fill in [colour] behind the words, which then turn black or
  /// white.
  final bool pill;
  final bool shadow;

  bool get isLight => colour.computeLuminance() > 0.4;

  TextLook copyWith({
    TextFont? font,
    double? size,
    Color? colour,
    TextAlign? align,
    bool? upper,
    bool? pill,
    bool? shadow,
  }) =>
      TextLook(
        font: font ?? this.font,
        size: size ?? this.size,
        colour: colour ?? this.colour,
        align: align ?? this.align,
        upper: upper ?? this.upper,
        pill: pill ?? this.pill,
        shadow: shadow ?? this.shadow,
      );

  /// The words as drawn.
  String shown(String text) => upper ? text.toUpperCase() : text;

  /// The words' style at [size] times [scale]: the text field in the
  /// editor uses the same one as the canvas.
  TextStyle textStyle({double scale = 1}) {
    final ink =
        pill ? (isLight ? const Color(0xFF14120F) : Colors.white) : colour;
    return font.style.copyWith(
      fontSize: size * scale,
      height: 1.1,
      color: ink,
      shadows: shadow && !pill
          ? [
              Shadow(
                color: const Color(0x66000000),
                blurRadius: 14 * scale,
                offset: Offset(0, 3 * scale),
              ),
            ]
          : null,
    );
  }

  /// The pill behind the words, when on.
  BoxDecoration? decoration({double scale = 1}) => pill
      ? BoxDecoration(
          color: colour,
          borderRadius: BorderRadius.circular(size * 0.42 * scale),
        )
      : null;

  EdgeInsets padding({double scale = 1}) => pill
      ? EdgeInsets.symmetric(
          horizontal: size * 0.42 * scale,
          vertical: size * 0.16 * scale,
        )
      : EdgeInsets.zero;

  Map<String, Object?> toJson() => {
        'font': font.name,
        'size': size,
        'colour': colour.toARGB32(),
        'align': align.name,
        'upper': upper,
        'pill': pill,
        'shadow': shadow,
      };

  @override
  bool operator ==(Object other) =>
      other is TextLook &&
      other.font == font &&
      other.size == size &&
      other.colour == colour &&
      other.align == align &&
      other.upper == upper &&
      other.pill == pill &&
      other.shadow == shadow;

  @override
  int get hashCode =>
      Object.hash(font, size, colour, align, upper, pill, shadow);
}

/// Keeps typed text within [ownTextMaxLength] characters and
/// [ownTextMaxLines] lines.
class OwnTextLimit extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final lines = '\n'.allMatches(newValue.text).length + 1;
    if (newValue.text.characters.length > ownTextMaxLength ||
        lines > ownTextMaxLines) {
      return oldValue;
    }
    return newValue;
  }
}

/// A person's text at canvas units, for the canvas and the export alike.
class OwnTextView extends StatelessWidget {
  const OwnTextView({required this.text, required this.look, super.key});

  final String text;
  final TextLook look;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: Container(
            padding: look.padding(),
            decoration: look.decoration(),
            child: Text(
              look.shown(text),
              textAlign: look.align,
              style: look.textStyle(),
            ),
          ),
        ),
      );
}
