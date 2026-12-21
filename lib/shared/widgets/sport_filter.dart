import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/l10n/l10n.dart';

/// The filter's sport for [kind]: "other" counts as Workout, as its name
/// does everywhere.
SportKind filterSport(SportKind kind) =>
    kind == SportKind.other ? SportKind.workout : kind;

/// The sports present in [kinds], in the forms' order (Run, Ride, Hike,
/// Walk, Workout, Pilates).
List<SportKind> sportsIn(Iterable<SportKind> kinds) {
  final present = kinds.map(filterSport).toSet();
  return [...SportKind.values.where(present.contains)];
}

/// A row of buttons: All, then each sport present, names only (Francisco,
/// 8 Dec 2026: no numbers). Hidden with fewer than two sports, where there
/// is nothing to filter. Used on Home (activities) and See all (templates).
class SportFilter extends StatelessWidget {
  const SportFilter({
    required this.sports,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// From [sportsIn].
  final List<SportKind> sports;

  /// Null: All.
  final SportKind? selected;
  final ValueChanged<SportKind?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (sports.length < 2) return const SizedBox.shrink();
    final l10n = context.l10n;
    Widget chip(SportKind? sport, String label) => Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: ChoiceChip(
            avatar: sport == null ? null : Icon(sportIcon(sport), size: 18),
            label: Text(label),
            selected: selected == sport,
            showCheckmark: false,
            onSelected: (_) => onChanged(sport),
          ),
        );
    return Semantics(
      container: true,
      label: l10n.filterBySport,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Row(
          children: [
            chip(null, l10n.filterAll),
            for (final sport in sports) chip(sport, sportName(l10n, sport)),
          ],
        ),
      ),
    );
  }
}
