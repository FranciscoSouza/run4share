import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/l10n/l10n.dart';

/// The filter's sport for [kind]: "other" counts as Workout, as its name
/// does everywhere.
SportKind filterSport(SportKind kind) =>
    kind == SportKind.other ? SportKind.workout : kind;

/// The sports present in [kinds] with how many of each, in the forms'
/// order (Run, Ride, Hike, Walk, Workout).
Map<SportKind, int> sportCounts(Iterable<SportKind> kinds) {
  final counts = <SportKind, int>{};
  for (final kind in kinds) {
    final sport = filterSport(kind);
    counts[sport] = (counts[sport] ?? 0) + 1;
  }
  return {
    for (final sport in SportKind.values)
      if (counts[sport] case final n?) sport: n,
  };
}

/// A row of buttons: All, then each sport present, with its count when
/// [showCounts]. Hidden
/// with fewer than two sports, where there is nothing to filter
/// (Francisco, Dec 2026). Used on Home (activities) and See all
/// (templates).
class SportFilter extends StatelessWidget {
  const SportFilter({
    required this.counts,
    required this.selected,
    required this.onChanged,
    this.showCounts = true,
    super.key,
  });

  /// Home shows how many activities; See all shows none.
  final bool showCounts;

  /// From [sportCounts].
  final Map<SportKind, int> counts;

  /// Null: All.
  final SportKind? selected;
  final ValueChanged<SportKind?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (counts.length < 2) return const SizedBox.shrink();
    final l10n = context.l10n;
    final total = counts.values.fold(0, (a, b) => a + b);
    Widget chip(SportKind? sport, String label, int count) => Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: ChoiceChip(
            avatar: sport == null ? null : Icon(sportIcon(sport), size: 18),
            label: Text(showCounts ? '$label  $count' : label),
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
            chip(null, l10n.filterAll, total),
            for (final MapEntry(key: sport, value: count) in counts.entries)
              chip(sport, sportName(l10n, sport), count),
          ],
        ),
      ),
    );
  }
}
