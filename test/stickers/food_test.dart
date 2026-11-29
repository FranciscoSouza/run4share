import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/pro/free_items.dart';
import 'package:run4share/features/stickers/food.dart';
import 'package:run4share/l10n/app_localizations.dart';

void main() {
  String say(String lang, double kcal, Food food) => foodAmountText(
        lookupAppLocalizations(Locale(lang)),
        food,
        FoodAmount.of(kcal, food),
      );

  test('rounded to halves, never under a half, whole from ten', () {
    expect(FoodAmount.of(343, Food.burger).text, '½');
    expect(FoodAmount.of(750, Food.burger).text, '1½');
    expect(FoodAmount.of(500, Food.burger).text, '1');
    expect(FoodAmount.of(20, Food.burger).text, '½', reason: 'at least ½');
    expect(FoodAmount.of(1470, Food.banana).text, '14');
    expect(FoodAmount.of(1100, Food.banana).text, '10');
  });

  test('plural-aware in every language', () {
    expect(say('en', 343, Food.burger), 'half a burger');
    expect(say('en', 520, Food.burger), '1 burger');
    expect(say('en', 750, Food.burger), '1½ burgers');
    expect(say('en', 1470, Food.banana), '14 bananas');
    expect(say('en', 420, Food.soda), '3 cans of soda');
    expect(say('pt', 50, Food.banana), 'meia banana');
    expect(say('pt', 750, Food.burger), '1½ hambúrgueres');
    expect(say('es', 210, Food.banana), '2 plátanos');
    expect(say('fr', 100, Food.pizza), 'une demi-part de pizza');
    expect(say('de', 1000, Food.burger), '2 Burger');
    expect(say('de', 105, Food.banana), '1 Banane');
  });

  test('banana and burger are free, the rest Pro', () {
    expect(
      Food.values.where((f) => extraIsFree(ExtraKind.food, f.name)),
      [Food.banana, Food.burger],
    );
  });

  test('Surprise me: the roundest amount, at least one', () {
    // 1000 kcal: 2 burgers exactly beats 9.5 bananas.
    expect(surpriseFood(1000, Food.values), Food.burger);
    // 280 kcal: 2 cans of soda; free choices give ~2½ bananas.
    expect(surpriseFood(280, Food.values), Food.soda);
    expect(surpriseFood(280, [Food.banana, Food.burger]), Food.banana);
    // 120 kcal: under one burger isn't picked over ~1 banana.
    expect(surpriseFood(120, [Food.banana, Food.burger]), Food.banana);
  });
}
