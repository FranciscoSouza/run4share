import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';

/// Explains why a route's ends may be worth hiding and asks, the first time
/// a route is used. False when the question is still open (the sheet was
/// closed with Back), so nothing is shared meanwhile.
Future<bool> askRoutePrivacy(BuildContext context, WidgetRef ref) async {
  if (ref.read(routePrivacyProvider).asked) return true;
  final hide = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => const _Sheet(),
  );
  if (hide == null) return false;
  ref.track(AnalyticsEvent.routePrivacy, {
    'value': hide ? 'on' : 'off',
    'from': 'sheet',
  });
  await ref.read(routePrivacyProvider.notifier).setHidden(hide: hide);
  return true;
}

/// "500 m" or "0.3 mi" for one of [routeHideChoices].
String routeHideDistance(BuildContext context, Units units, int metres) {
  final number = NumberFormat(
    '0.#',
    Localizations.localeOf(context).toString(),
  );
  return switch (units) {
    Units.km => metres < 1000
        ? '$metres m'
        : '${number.format(metres / 1000)} ${context.l10n.unitKm}',
    Units.mi => '${number.format(metres / 1609.344)} ${context.l10n.unitMi}',
  };
}

class _Sheet extends ConsumerWidget {
  const _Sheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final privacy = ref.watch(routePrivacyProvider);
    Widget picture(String name, {required bool hide}) => Expanded(
          child: Column(
            children: [
              RoutePicture(privacy: privacy.copyWith(hide: hide)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                name,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          children: [
            Text(
              l10n.routeAskTitle,
              style: theme.textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                picture(l10n.routeAskWhole, hide: false),
                const SizedBox(width: AppSpacing.lg),
                picture(l10n.routeAskHidden, hide: true),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.routeAskBody(
                routeHideDistance(
                  context,
                  ref.watch(unitsProvider),
                  privacy.metres,
                ),
              ),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l10n.routeAskHide,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(l10n.routeAskShow),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sample 10 km route: whole, with the home it starts from, or as others
/// see it with its ends hidden.
class RoutePicture extends StatelessWidget {
  const RoutePicture({required this.privacy, this.height = 120, super.key});

  final RoutePrivacy privacy;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _RoutePicturePainter(
              privacy,
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );
}

final List<(double, double)> _sample = decodePolyline(
  sampleActivityFor(SportKind.run, name: '').polyline!,
);

class _RoutePicturePainter extends CustomPainter {
  const _RoutePicturePainter(this.privacy, this.colour);

  final RoutePrivacy privacy;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 14.0;
    // The whole route's frame in both pictures, so they line up.
    final map = RouteProjection(_sample, size.shortestSide - pad * 2);
    canvas.translate(
      (size.width - map.size.width) / 2,
      (size.height - map.size.height) / 2,
    );
    final line = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final part in visibleRoute(_sample, privacy)) {
      canvas.drawPath(
        Path()..addPolygon([for (final p in part) map.offset(p)], false),
        line,
      );
    }
    final home = map.offset(_sample.first);
    if (privacy.hide) {
      final hole = routeHoles(_sample, privacy).first;
      canvas.drawCircle(
        map.offset(hole.centre),
        hole.radius * map.perMetre,
        Paint()..color = colour.withValues(alpha: 0.16),
      );
      return;
    }
    const icon = AppIcons.home;
    final text = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 16,
          color: AppColors.neutral0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.drawCircle(home, 13, Paint()..color = AppColors.warning60);
    text
      ..paint(canvas, home - text.size.center(Offset.zero))
      ..dispose();
  }

  @override
  bool shouldRepaint(_RoutePicturePainter old) =>
      old.privacy != privacy || old.colour != colour;
}
