import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';

/// The small blue "NEW" pill, ProBadge's sibling.
class NewBadge extends StatelessWidget {
  const NewBadge({this.small = false, super.key});

  /// The toolbar's size.
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 6 : 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        context.l10n.newBadge,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.neutral0,
              fontSize: small ? 10 : null,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// A tile's corner badge: NEW while [itemId] is new, else PRO when
/// [pro], else nothing. NEW wins so the tile isn't crowded; PRO still
/// shows on use. With [both], a new Pro item shows NEW and PRO side by
/// side (See all's tiles have room; Francisco, Dec 2026).
class ItemBadge extends ConsumerWidget {
  const ItemBadge({
    required this.itemId,
    this.pro = false,
    this.both = false,
    super.key,
  });

  final String itemId;
  final bool pro;
  final bool both;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(newItemsProvider);
    final news = ref.read(newItemsProvider.notifier);
    if (news.isNew(itemId)) {
      news.seen(itemId);
      if (both && pro) {
        return const Row(
          mainAxisSize: MainAxisSize.min,
          children: [NewBadge(), SizedBox(width: 4), ProBadge()],
        );
      }
      return const NewBadge();
    }
    return pro ? const ProBadge() : const SizedBox.shrink();
  }
}
