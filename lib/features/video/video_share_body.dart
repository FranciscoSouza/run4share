import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/share/share_action_button.dart';
import 'package:run4share/features/video/finished_video.dart';
import 'package:run4share/l10n/l10n.dart';

/// Share, for a video the app makes: it plays, with Save, Instagram and
/// More under it. The file is made by the first one tapped.
class VideoShareBody extends StatelessWidget {
  const VideoShareBody({
    required this.label,
    required this.preview,
    required this.ready,
    required this.onAction,
    this.progress,
    this.message,
    this.busy,
    super.key,
  });

  /// What the preview shows, read aloud.
  final String label;
  final Widget preview;

  /// The line above the buttons before anything is tapped.
  final String ready;
  final ValueChanged<VideoAction> onAction;

  /// While the file is being made, 0 to 1.
  final double? progress;

  /// How the last button ended, in that line too: a snackbar would cover
  /// the buttons.
  final String? message;
  final VideoAction? busy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    Widget button(VideoAction action, IconData icon, String label) => Expanded(
          child: ShareActionButton(
            icon: icon,
            label: label,
            primary: action == VideoAction.save,
            busy: busy == action,
            onTap: busy == null ? () => onAction(action) : null,
          ),
        );
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Semantics(
                  image: true,
                  label: label,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.thumb),
                    child: preview,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              children: [
                SizedBox(
                  height: 4,
                  child: progress == null
                      ? null
                      : LinearProgressIndicator(value: progress),
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  liveRegion: message != null,
                  child: Text(
                    switch (progress) {
                      final p? => l10n.videoMaking((p * 100).floor()),
                      null => message ?? ready,
                    },
                    textAlign: TextAlign.center,
                    style: message == null ? text.bodySmall : text.titleSmall,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                button(VideoAction.save, AppIcons.download, l10n.shareSave),
                button(
                  VideoAction.instagram,
                  AppIcons.story,
                  l10n.shareInstagram,
                ),
                button(
                  VideoAction.more,
                  AppIcons.moreHorizontal,
                  l10n.shareMore,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
