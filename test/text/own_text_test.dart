import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/text/own_text.dart';

void main() {
  test('a look survives its JSON', () {
    const look = TextLook(
      font: TextFont.pacifico,
      size: 180,
      colour: Color(0xFFF0655C),
      align: TextAlign.left,
      upper: true,
      pill: true,
      shadow: false,
    );
    expect(TextLook.fromJson(look.toJson()), look);
    expect(TextLook.fromJson(null), const TextLook());
    expect(
      TextLook.fromJson(const {'font': 'gone', 'size': 9999}),
      const TextLook(size: TextLook.maxSize),
      reason: 'unknown font and too big a size fall back',
    );
  });

  test('a text sticker keeps its words and look in the creation', () {
    const draft = CreationDraft(
      activityId: 1,
      photoId: 'p',
      format: ShareFormat.story,
      crop: Rect.fromLTWH(0, 0, 1, 1),
      themeId: 'inline-top',
    );
    const look = TextLook(font: TextFont.caveat, pill: true);
    final withText = draft.copyWith(
      extras: [
        const ExtraSticker(
          id: 1,
          kind: ExtraKind.text,
          value: 'Hello\nthere',
          look: look,
          // Its Surface is saved beside the look, under its own key.
          placement: StickerPlacement(
            center: Offset(0.5, 0.5),
            surface: StickerSurface(look: SurfaceLook.light),
          ),
        ),
        // A phrase and a stamp from before phase 41 still read back.
        const ExtraSticker(
          id: 2,
          kind: ExtraKind.phrase,
          value: 'tired.1',
          placement: StickerPlacement(center: Offset(0.5, 0.5)),
        ),
        const ExtraSticker(
          id: 3,
          kind: ExtraKind.stamp,
          value: 'earlyBird',
          placement: StickerPlacement(center: Offset(0.5, 0.5)),
        ),
      ],
    );
    final back = CreationDraft.fromJson(withText.toJson())!;
    expect(back.extras, hasLength(3));
    expect(back.extras[0].value, 'Hello\nthere');
    expect(back.extras[0].look, look);
    expect(back.extras[0].placement.surface.look, SurfaceLook.light);
    expect(back.extras[1].look, isNull);
    expect(back.extras[2].kind, ExtraKind.stamp);
  });

  test('typing stops at 60 characters and 3 lines', () {
    final limit = OwnTextLimit();
    TextEditingValue type(String before, String after) =>
        limit.formatEditUpdate(
          TextEditingValue(text: before),
          TextEditingValue(text: after),
        );
    final sixty = 'a' * 60;
    expect(type('', sixty).text, sixty);
    expect(type(sixty, '${sixty}b').text, sixty);
    expect(type('a\nb', 'a\nb\nc').text, 'a\nb\nc');
    expect(type('a\nb\nc', 'a\nb\nc\n').text, 'a\nb\nc');
    // Emoji count as one character each.
    expect(type('', '🔥' * 60).text, '🔥' * 60);
  });

  test('a pill turns the words black or white', () {
    const light = TextLook(colour: Color(0xFFFFC93C), pill: true);
    expect(light.textStyle().color, const Color(0xFF14120F));
    expect(light.textStyle().shadows, isNull);
    const dark = TextLook(colour: Color(0xFF0077BD), pill: true);
    expect(dark.textStyle().color, Colors.white);
    expect(const TextLook().textStyle(scale: 0.5).fontSize, 55);
  });
}
