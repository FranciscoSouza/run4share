import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/theme_messages.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_canvas.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// What a Popular template looks like, its pictures to choose from, and
/// the steps to use it. "Use this template" asks whether to keep the
/// template's picture or choose one from the gallery (Francisco, Dec 2026:
/// users expected to post the template's picture).
class TemplatePreviewScreen extends ConsumerStatefulWidget {
  const TemplatePreviewScreen({
    required this.templateId,
    this.activityId,
    this.embedded = false,
    super.key,
  });

  final String templateId;

  /// Beside the list of templates, on an open Duo.
  final bool embedded;

  /// The workout already chosen on Create; null: it's asked next.
  final int? activityId;

  @override
  ConsumerState<TemplatePreviewScreen> createState() =>
      _TemplatePreviewScreenState();
}

class _TemplatePreviewScreenState extends ConsumerState<TemplatePreviewScreen> {
  /// Index in the template's pictures.
  int _picture = 0;

  /// The chosen workout, when the template can be filled with it.
  Activity? _activity(StoryTemplate template, {required bool watch}) {
    final id = widget.activityId;
    if (id == null) return null;
    final provider = activityByIdProvider(id);
    final activity = (watch ? ref.watch(provider) : ref.read(provider)).value;
    if (activity == null) return null;
    final format = ActivityFormat(
      l10n: context.l10n,
      locale: Localizations.localeOf(context).toString(),
      units: ref.read(unitsProvider),
    );
    final data = stickerDataFor(activity, format);
    return data.supports(template.theme) ? activity : null;
  }

  Future<void> _use(StoryTemplate template) async {
    final isPro = ref.read(isProProvider);
    final pictures = template.pictures;
    // Pro without Pro goes to the Pro screen without asking.
    if (templateLocked(template, isPro: isPro) || pictures.isEmpty) {
      useTemplate(
        context,
        ref,
        template,
        isPro: isPro,
        picture: null,
        activityId: _activity(template, watch: false)?.id,
      );
      return;
    }
    final picture = pictures[_picture.clamp(0, pictures.length - 1)];
    final choice = await showModalBottomSheet<_PictureChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => _PictureSheet(picture: picture),
    );
    if (choice == null || !mounted) return;
    useTemplate(
      context,
      ref,
      template,
      isPro: isPro,
      picture: choice == _PictureChoice.template ? picture : null,
      activityId: _activity(template, watch: false)?.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final template = templateById(widget.templateId);
    final back = IconButton(
      icon: const Icon(AppIcons.back, size: 30),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => context.pop(),
    );
    if (template == null) return Scaffold(appBar: AppBar(leading: back));

    final pictures = template.pictures;
    final shown = pictures.isEmpty
        ? null
        : pictures[_picture.clamp(0, pictures.length - 1)];
    final activity = _activity(template, watch: true);
    final steps = [
      if (activity == null) l10n.templateStep1,
      l10n.templateStep2,
      l10n.templateStep3,
    ];
    // Anyone can look; using a Pro template needs Pro.
    final locked = templateLocked(
      template,
      isPro: ref.watch(isProProvider),
    );
    final canvas = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: TemplateCanvas(
          template: template,
          picture: shown,
          activity: activity,
        ),
      ),
    );
    final about = (activity == null ? l10n.templateSample : l10n.templateYours)(
      '${template.format.width}:${template.format.height}',
      themeMetricNames(l10n, template.theme),
    );
    final pictureRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, picture) in pictures.indexed)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: _PictureTile(
              picture: picture,
              label: l10n.templatePictureNumber(i + 1),
              selected: i == _picture,
              onTap: () => setState(() => _picture = i),
            ),
          ),
      ],
    );
    final stepRows = [
      for (final (i, step) in steps.indexed) StepRow(number: i + 1, text: step),
    ];
    final use = AppButton(
      label: l10n.templateUse,
      onPressed: () => _use(template),
    );
    if (widget.embedded) {
      return StageColumn(
        stage: canvas,
        title: template.name,
        badge: locked ? const ProBadge() : null,
        subtitle: about,
        controls: [if (pictures.length > 1) Center(child: pictureRow)],
        footer: use,
      );
    }
    if (context.windowShape.hasRail) {
      return StagePage(
        stage: canvas,
        title: template.name,
        badge: locked ? const ProBadge() : null,
        subtitle: about,
        controls: [
          if (pictures.length > 1) ...[
            if (context.windowShape.isWide)
              Text(l10n.templatePictures, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: context.windowShape.isWide
                  ? AlignmentDirectional.centerStart
                  : Alignment.center,
              child: pictureRow,
            ),
          ],
          if (context.windowShape.isWide) ...[
            const SizedBox(height: AppSpacing.lg),
            ...stepRows,
          ],
        ],
        footer: use,
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: back,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(template.name)),
            if (locked) ...[
              const SizedBox(width: AppSpacing.sm),
              const ProBadge(),
            ],
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 420),
                      child: canvas,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    about,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  if (pictures.length > 1) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.templatePictures,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    pictureRow,
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  ...stepRows,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: use,
            ),
          ],
        ),
      ),
    );
  }
}

/// One numbered step of using a template.
class StepRow extends StatelessWidget {
  const StepRow({required this.number, required this.text, super.key});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary95,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.primary30,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

/// A 9:16 thumbnail of one of the template's pictures.
class _PictureTile extends StatelessWidget {
  const _PictureTile({
    required this.picture,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String picture;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 96,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.thumb + 2),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : Colors.transparent,
              width: 3,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.thumb - 2),
            child: Image.asset(
              templatePicturePath(picture),
              fit: BoxFit.cover,
              cacheWidth: 120,
            ),
          ),
        ),
      ),
    );
  }
}

enum _PictureChoice { template, own }

/// "Which picture?": the template's (straight to the editor) or one from
/// the gallery (pick, then crop).
class _PictureSheet extends StatelessWidget {
  const _PictureSheet({required this.picture});

  final String picture;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget option({
      required Widget leading,
      required String title,
      required String subtitle,
      required _PictureChoice value,
    }) =>
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          leading: leading,
          title: Text(title, style: theme.textTheme.titleMedium),
          subtitle: Text(subtitle),
          onTap: () => Navigator.of(context).pop(value),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(
                l10n.templateWhichPicture,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            option(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.thumb - 2),
                child: Image.asset(
                  templatePicturePath(picture),
                  width: 40,
                  height: 70,
                  fit: BoxFit.cover,
                  cacheWidth: 90,
                ),
              ),
              title: l10n.templateUseItsPicture,
              subtitle: l10n.templateUseItsPictureHint,
              value: _PictureChoice.template,
            ),
            option(
              leading: Container(
                width: 40,
                height: 70,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.thumb - 2),
                ),
                child: const Icon(AppIcons.image),
              ),
              title: l10n.templateUseMyPhoto,
              subtitle: l10n.templateUseMyPhotoHint,
              value: _PictureChoice.own,
            ),
          ],
        ),
      ),
    );
  }
}
