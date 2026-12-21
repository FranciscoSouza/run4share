import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/features/editor/sticker_view.dart' show canvasUnits;
import 'package:run4share/features/text/own_text.dart';
import 'package:run4share/l10n/l10n.dart';

/// What the typing screen gives back: the words and how they look.
typedef OwnText = ({String text, TextLook look});

/// The typing screen over the editor (the approved design's screen 2): the
/// picture dims, the words appear in their look as they are typed, with
/// the size on the left and alignment, capitals, pill, shadow, fonts and
/// colours above the keyboard. Null when cancelled. [scale] is the
/// canvas's size on screen per canvas unit, so the words show at the size
/// they will have.
///
/// [picture] is a still of the canvas: shown full size, blurred and dimmed
/// behind the words, in place of the editor and its buttons (Francisco,
/// 21 Dec 2026: the editor showing through was hard to read).
Future<OwnText?> showOwnTextEditor(
  BuildContext context, {
  required double scale,
  ui.Image? picture,
  String text = '',
  TextLook look = const TextLook(),
}) =>
    Navigator.of(context).push<OwnText>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 160),
        reverseTransitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (context, _, __) => OwnTextEditor(
          text: text,
          look: look,
          scale: scale,
          picture: picture,
        ),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

/// White, to read on any picture.
final ButtonStyle _onPicture =
    TextButton.styleFrom(foregroundColor: Colors.white);

/// The strip under the tools: the dark keyboard's grey, so tools and
/// keyboard read as one block.
const _tray = Color(0xFF2B2B2E);

class OwnTextEditor extends StatefulWidget {
  const OwnTextEditor({
    required this.text,
    required this.look,
    required this.scale,
    this.picture,
    super.key,
  });

  final String text;
  final TextLook look;
  final double scale;
  final ui.Image? picture;

  @override
  State<OwnTextEditor> createState() => _OwnTextEditorState();
}

class _OwnTextEditorState extends State<OwnTextEditor> {
  late final _controller = TextEditingController(text: widget.text);
  late TextLook _look = widget.look;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    widget.picture?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _set(TextLook look) => setState(() => _look = look);

  void _done() => Navigator.pop<OwnText>(
        context,
        (text: _controller.text.trim(), look: _look),
      );

  void _upper() {
    final upper = !_look.upper;
    if (upper) {
      _controller.value = _controller.value.copyWith(
        text: _controller.text.toUpperCase(),
      );
    }
    _set(_look.copyWith(upper: upper));
  }

  Future<void> _pickColour() async {
    final colour = await showModalBottomSheet<Color>(
      context: context,
      builder: (context) => _ColourPicker(start: _look.colour),
    );
    if (colour != null) _set(_look.copyWith(colour: colour));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = _controller.text.characters.length;
    final picture = widget.picture;
    final screen = MediaQuery.sizeOf(context);
    // The words at the size they will have on the picture as shown here.
    final scale = picture == null
        ? widget.scale
        : math.min(
              screen.width,
              screen.height * picture.width / picture.height,
            ) /
            canvasUnits;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Theme(
      // The app's dark theme, as on every creation screen.
      data: AppTheme.dark,
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Outside the Scaffold: the keyboard covers the picture's
            // lower part instead of shrinking it.
            if (picture != null)
              Center(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: RawImage(image: picture, fit: BoxFit.contain),
                ),
              ),
            const ColoredBox(color: Color(0xA6000000)),
            Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _topBar(l10n, count),
                    Expanded(
                      child: Row(
                        children: [
                          LayoutBuilder(
                            builder: (context, box) => SizedBox(
                              height: math.min(box.maxHeight * 0.7, 220),
                              child: _SizeSlider(
                                value: _look.size,
                                label: l10n.textSize,
                                onChanged: (v) => _set(_look.copyWith(size: v)),
                              ),
                            ),
                          ),
                          Expanded(child: Center(child: _field(l10n, scale))),
                          const SizedBox(width: 48),
                        ],
                      ),
                    ),
                    ColoredBox(
                      color: _tray,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: AppSpacing.sm,
                          bottom: AppSpacing.sm + (keyboard ? 0 : bottom),
                        ),
                        child: Column(
                          children: [
                            _Tools(look: _look, onLook: _set, onUpper: _upper),
                            const SizedBox(height: AppSpacing.sm),
                            _Fonts(
                              selected: _look.font,
                              onFont: (f) => _set(_look.copyWith(font: f)),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _Colours(
                              selected: _look.colour,
                              onColour: (c) => _set(_look.copyWith(colour: c)),
                              onMore: _pickColour,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(AppLocalizations l10n, int count) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          children: [
            TextButton(
              style: _onPicture,
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            Expanded(
              child: Text(
                l10n.textCount(count, ownTextMaxLength),
                textAlign: TextAlign.center,
                style: AppTheme.dark.textTheme.labelLarge?.copyWith(
                  color: Colors.white70,
                ),
              ),
            ),
            TextButton(
              style: _onPicture,
              onPressed: _done,
              child: Text(
                l10n.actionDone,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );

  Widget _field(AppLocalizations l10n, double scale) {
    final style = _look.textStyle(scale: scale);
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 940 * scale),
        child: Container(
          padding: _look.padding(scale: scale),
          decoration: _look.decoration(scale: scale),
          child: IntrinsicWidth(
            child: TextField(
              controller: _controller,
              autofocus: true,
              style: style,
              textAlign: _look.align,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: style.color,
              inputFormatters: [
                OwnTextLimit(),
                if (_look.upper) const _Upper(),
              ],
              decoration: InputDecoration.collapsed(
                hintText: l10n.textTypeYourOwn,
                hintStyle: style.copyWith(
                  color: style.color?.withValues(alpha: 0.45),
                ),
              ).copyWith(
                semanticCounterText: l10n.textYourText,
                // The app's fields have a box and a fill; the words float.
                filled: false,
                focusedBorder: InputBorder.none,
                enabledBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Upper extends TextInputFormatter {
  const _Upper();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

/// The size, standing on the left as in the design.
class _SizeSlider extends StatelessWidget {
  const _SizeSlider({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final double value;
  final String label;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 48,
        child: RotatedBox(
          quarterTurns: 3,
          child: Slider(
            value: value,
            min: TextLook.minSize,
            max: TextLook.maxSize,
            label: label,
            semanticFormatterCallback: (v) => '$label ${v.round()}',
            onChanged: onChanged,
          ),
        ),
      );
}

/// Alignment, capitals, pill and shadow.
class _Tools extends StatelessWidget {
  const _Tools({
    required this.look,
    required this.onLook,
    required this.onUpper,
  });

  final TextLook look;
  final ValueChanged<TextLook> onLook;
  final VoidCallback onUpper;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final next = switch (look.align) {
      TextAlign.left => TextAlign.right,
      TextAlign.right => TextAlign.center,
      _ => TextAlign.left,
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: l10n.textAlignment,
          icon: Icon(
            switch (look.align) {
              TextAlign.left => AppIcons.alignLeft,
              TextAlign.right => AppIcons.alignRight,
              _ => AppIcons.alignCentre,
            },
          ),
          onPressed: () => onLook(look.copyWith(align: next)),
        ),
        IconButton(
          tooltip: l10n.textCapitals,
          isSelected: look.upper,
          icon: const Icon(AppIcons.caseAsTyped),
          selectedIcon: const Icon(AppIcons.caseUpper),
          onPressed: onUpper,
        ),
        const SizedBox(width: AppSpacing.sm),
        FilterChip(
          label: Text(l10n.textPill),
          selected: look.pill,
          showCheckmark: false,
          onSelected: (on) => onLook(look.copyWith(pill: on)),
        ),
        const SizedBox(width: AppSpacing.sm),
        FilterChip(
          label: Text(l10n.textShadow),
          selected: look.shadow,
          showCheckmark: false,
          onSelected: (on) => onLook(look.copyWith(shadow: on)),
        ),
      ],
    );
  }
}

/// "Aa" in each of the seven fonts.
class _Fonts extends StatelessWidget {
  const _Fonts({required this.selected, required this.onFont});

  final TextFont selected;
  final ValueChanged<TextFont> onFont;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        children: [
          for (final font in TextFont.values)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Semantics(
                button: true,
                selected: font == selected,
                label: '${l10n.textFont} ${font.index + 1}',
                excludeSemantics: true,
                child: InkResponse(
                  onTap: () => onFont(font),
                  child: Container(
                    width: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: font == selected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    child: Text(
                      'Aa',
                      style: font.style.copyWith(
                        fontSize: 18,
                        height: 1,
                        color: font == selected ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The seven swatches and the full picker.
class _Colours extends StatelessWidget {
  const _Colours({
    required this.selected,
    required this.onColour,
    required this.onMore,
  });

  final Color selected;
  final ValueChanged<Color> onColour;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final other = !textColours.contains(selected);
    Widget dot({
      required Color? colour,
      required bool on,
      required VoidCallback onTap,
      required String label,
      Widget? child,
    }) =>
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: Semantics(
            button: true,
            selected: on,
            label: label,
            excludeSemantics: true,
            child: InkResponse(
              onTap: onTap,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colour,
                  gradient: colour == null
                      ? const SweepGradient(
                          colors: [
                            Color(0xFFFF3B30),
                            Color(0xFFFFC93C),
                            Color(0xFF4FC47F),
                            Color(0xFF4CC9FF),
                            Color(0xFF0077BD),
                            Color(0xFFB45CF0),
                            Color(0xFFFF3B30),
                          ],
                        )
                      : null,
                  border: Border.all(
                    color: on ? Colors.white : Colors.white38,
                    width: on ? 3 : 1.5,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        );
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        children: [
          for (final (i, colour) in textColours.indexed)
            dot(
              colour: colour,
              on: colour == selected,
              label: '${l10n.textColour} ${i + 1}',
              onTap: () => onColour(colour),
            ),
          dot(
            colour: other ? selected : null,
            on: other,
            label: l10n.textMoreColours,
            onTap: onMore,
            child: other
                ? null
                : const Icon(AppIcons.palette, size: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Any colour: a hue and a shade.
class _ColourPicker extends StatefulWidget {
  const _ColourPicker({required this.start});

  final Color start;

  @override
  State<_ColourPicker> createState() => _ColourPickerState();
}

class _ColourPickerState extends State<_ColourPicker> {
  late final HSLColor _start = HSLColor.fromColor(widget.start);
  late double _hue = _start.hue;

  /// Lightness, kept off pure black and white (those are swatches).
  late double _shade = _start.lightness.clamp(0.15, 0.85);

  Color get _colour => HSLColor.fromAHSL(1, _hue, 0.85, _shade).toColor();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget track(List<Color> colours, Widget slider) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(colors: colours),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
              ),
              child: slider,
            ),
          ],
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.textPickColour,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _colour,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.textHue, style: theme.textTheme.labelLarge),
            track(
              [
                for (var h = 0; h <= 360; h += 60)
                  HSLColor.fromAHSL(1, h.toDouble(), 0.85, 0.5).toColor(),
              ],
              Slider(
                value: _hue,
                max: 360,
                label: l10n.textHue,
                onChanged: (v) => setState(() => _hue = v),
              ),
            ),
            Text(l10n.textShade, style: theme.textTheme.labelLarge),
            track(
              [
                HSLColor.fromAHSL(1, _hue, 0.85, 0.15).toColor(),
                HSLColor.fromAHSL(1, _hue, 0.85, 0.5).toColor(),
                HSLColor.fromAHSL(1, _hue, 0.85, 0.85).toColor(),
              ],
              Slider(
                value: _shade,
                min: 0.15,
                max: 0.85,
                label: l10n.textShade,
                onChanged: (v) => setState(() => _shade = v),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _colour),
                child: Text(l10n.actionDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
