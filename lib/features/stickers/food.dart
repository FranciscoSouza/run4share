import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/l10n/l10n.dart';

/// Calories as food (phase 25): generic foods, no brands, rounded
/// average calories. Banana and burger are free; the rest are Pro.
/// A milkshake, not a beer, so the age rating stays 4+.
enum Food {
  banana(kcal: 105, icon: AppIcons.banana, free: true),
  burger(kcal: 500, icon: AppIcons.burger, free: true),
  milkshake(kcal: 350, icon: AppIcons.milkshake),
  soda(kcal: 140, icon: AppIcons.soda),
  latte(kcal: 190, icon: AppIcons.coffee),
  cupcake(kcal: 300, icon: AppIcons.cupcake),
  pizza(kcal: 285, icon: AppIcons.pizza),
  doughnut(kcal: 250, icon: AppIcons.doughnut);

  const Food({required this.kcal, required this.icon, this.free = false});

  /// One serving.
  final int kcal;
  final IconData icon;
  final bool free;
}

/// How many of a food some calories make, rounded to halves (whole from
/// ten up), never less than a half.
@immutable
class FoodAmount {
  const FoodAmount._(this.halves);

  factory FoodAmount.of(double kcal, Food food) {
    final servings = kcal / food.kcal;
    final halves =
        servings >= 10 ? servings.round() * 2 : (servings * 2).round();
    return FoodAmount._(halves < 1 ? 1 : halves);
  }

  /// The amount in halves: 3 is 1½.
  final int halves;

  /// "½", "1", "1½", "14".
  String get text {
    final whole = halves ~/ 2;
    final half = halves.isOdd ? '½' : '';
    return whole == 0 ? half : '$whole$half';
  }

  /// For the plural: 0 for a half, 1 for exactly one, 2 for more.
  int get count => switch (halves) {
        1 => 0,
        2 => 1,
        _ => 2,
      };

  /// How far the true amount sits from this one, in servings.
  static double roundness(double kcal, Food food) {
    final servings = kcal / food.kcal;
    return (servings - servings.round()).abs();
  }
}

/// "≈ 1½ burgers" without the ≈: the amount and the food's name.
String foodAmountText(AppLocalizations l10n, Food food, FoodAmount amount) {
  final a = amount.text;
  final c = amount.count;
  return switch (food) {
    Food.banana => l10n.foodBanana(c, a),
    Food.burger => l10n.foodBurger(c, a),
    Food.milkshake => l10n.foodMilkshake(c, a),
    Food.soda => l10n.foodSoda(c, a),
    Food.latte => l10n.foodLatte(c, a),
    Food.cupcake => l10n.foodCupcake(c, a),
    Food.pizza => l10n.foodPizza(c, a),
    Food.doughnut => l10n.foodDoughnut(c, a),
  };
}

/// The food's name alone, for its tile: "Burger".
String foodName(AppLocalizations l10n, Food food) => switch (food) {
      Food.banana => l10n.foodNameBanana,
      Food.burger => l10n.foodNameBurger,
      Food.milkshake => l10n.foodNameMilkshake,
      Food.soda => l10n.foodNameSoda,
      Food.latte => l10n.foodNameLatte,
      Food.cupcake => l10n.foodNameCupcake,
      Food.pizza => l10n.foodNamePizza,
      Food.doughnut => l10n.foodNameDoughnut,
    };

/// Surprise me: of [choices], the food whose amount lands nearest a
/// whole number of at least one (ties: the first). "2 burgers" beats
/// "3½ bananas".
Food surpriseFood(double kcal, Iterable<Food> choices) {
  Food? best;
  var bestScore = double.infinity;
  for (final food in choices) {
    final servings = kcal / food.kcal;
    // Under one serving isn't much of a joke.
    final score = FoodAmount.roundness(kcal, food) + (servings < 1 ? 1 : 0);
    if (score < bestScore) {
      best = food;
      bestScore = score;
    }
  }
  return best ?? Food.banana;
}
