import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/l10n/l10n.dart';

/// A template drawn with its sport's sample data on its photo (or
/// gradient), with its extras, through the same canvas as the editor.
class TemplateCanvas extends ConsumerWidget {
  const TemplateCanvas({
    required this.template,
    this.watermark = true,
    this.decodeWidth,
    this.picture,
    this.activity,
    super.key,
  });

  final StoryTemplate template;

  /// One of [StoryTemplate.pictures] to show instead of its own.
  final String? picture;
  final bool watermark;

  /// Whose figures are on it; null: the sport's sample.
  final Activity? activity;

  /// Decodes the photo this many pixels wide (small cards); null is full
  /// size.
  final int? decodeWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final units = ref.watch(unitsProvider);
    final activity = this.activity;
    final facts = activity == null
        ? sampleFactsFor(
            template.sport,
            name: sportName(l10n, template.sport),
            units: units,
          )
        : ref.watch(stickerFactsProvider(activity.id)) ??
            StickerFacts(activity: activity, units: units);
    // Of a real workout, only the extras it can draw.
    final extras = activity == null
        ? null
        : templateExtrasFor(
            template,
            facts,
            history: ref.watch(activitiesProvider).value ?? const [],
            l10n: l10n,
          ).$1;
    final data = stickerDataFor(
      facts.activity,
      ActivityFormat(
        l10n: l10n,
        locale: Localizations.localeOf(context).toString(),
        units: units,
      ),
    );
    final photo = switch (picture) {
      final p? when templatePhotos.contains(p) => templatePicturePath(p),
      _ => template.photo,
    };
    return StoryCanvas(
      format: template.format,
      background: photo != null
          ? Image.asset(photo, fit: BoxFit.cover, cacheWidth: decodeWidth)
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: template.colours,
                ),
              ),
            ),
      theme: template.theme,
      data: data,
      placement: StickerPlacement(center: template.stickerCenter),
      style: template.style,
      extras: [
        for (final extra in extras ?? const <ExtraSticker>[])
          CanvasItem(
            id: extra.id,
            placement: extra.placement,
            child: ExtraStickerView(
              kind: extra.kind,
              value: extra.value,
              facts: facts,
              frame: extra.frame,
              backing: extra.backing,
            ),
          ),
        for (final (i, extra) in extras == null
            ? template.extras.indexed
            : const <TemplateExtra>[].indexed)
          CanvasItem(
            id: i + 1,
            placement: StickerPlacement(
              center: extra.center,
              scale: extra.scale,
              rotation: extra.rotation,
            ),
            child: ExtraStickerView(
              kind: extra.kind,
              value: extra.value,
              facts: facts,
            ),
          ),
      ],
      watermark: watermark,
    );
  }
}
