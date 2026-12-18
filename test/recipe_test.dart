import 'package:flutter_test/flutter_test.dart';

import 'package:iosiosproject/models/recipe.dart';
import 'package:iosiosproject/widgets/cooking_animation.dart';
import 'package:iosiosproject/widgets/step_timer.dart';

void main() {
  final json = <String, dynamic>{
    'id': 1,
    'name': 'Classic Margherita Pizza',
    'ingredients': ['Pizza dough', 'Tomato sauce'],
    'instructions': ['Preheat the oven to 475°F.', 'Bake for 12-15 minutes.'],
    'prepTimeMinutes': 20,
    'cookTimeMinutes': 15,
    'servings': 4,
    'difficulty': 'Easy',
    'cuisine': 'Italian',
    'caloriesPerServing': 300,
    'tags': ['Pizza'],
    'image': 'https://cdn.dummyjson.com/recipe-images/1.webp',
    'rating': 5,
    'reviewCount': 98,
    'mealType': ['Dinner'],
  };

  test('fromJson turns an int rating into a double', () {
    final recipe = Recipe.fromJson(json);
    expect(recipe.rating, 5.0);
    expect(recipe.rating, isA<double>());
    expect(recipe.totalMinutes, 35);
  });

  test('toJson → fromJson keeps the data (disk cache)', () {
    final copy = Recipe.fromJson(Recipe.fromJson(json).toJson());
    expect(copy.name, 'Classic Margherita Pizza');
    expect(copy.ingredients.length, 2);
  });

  test('cooking action is detected from the step text', () {
    expect(detectAction('Preheat the oven'), CookAction.bake);
    expect(detectAction('Chop the onions'), CookAction.chop);
    expect(detectAction('Boil the pasta'), CookAction.boil);
    expect(detectAction('Whisk the eggs'), CookAction.mix);
    expect(detectAction('Knead the dough for 5 minutes'), CookAction.knead);
    expect(detectAction('Stir-fry the vegetables'), CookAction.fry);
    expect(detectAction('Season with salt and pepper'), CookAction.season);
    expect(detectAction('Make pancakes'), CookAction.prep);
  });

  test('TheMealDB recipe: long steps, ingredients and YouTube', () {
    final recipe = Recipe.fromMealDb({
      'idMeal': '52772',
      'strMeal': 'Teriyaki Chicken Casserole',
      'strCategory': 'Chicken',
      'strArea': 'Japanese',
      'strInstructions': 'STEP 1\r\nPreheat oven to 350° F.\r\n\r\n'
          'STEP 2\r\nCombine soy sauce and sugar in a pan. '
          'Simmer for 5 minutes.',
      'strMealThumb': 'https://www.themealdb.com/images/x.jpg',
      'strYoutube': 'https://www.youtube.com/watch?v=4aZr5hZXP_s',
      'strIngredient1': 'soy sauce',
      'strMeasure1': '3/4 cup',
      'strIngredient2': '',
    });

    expect(recipe.id, 52772);
    expect(recipe.instructions.length, 2);
    expect(recipe.instructions.first, 'Preheat oven to 350° F.');
    expect(recipe.ingredients, ['3/4 cup soy sauce']);
    expect(recipe.hasOwnVideo, isTrue);
    expect(recipe.cookMinutes, 5);
  });

  test('chosen animation wins over the automatic one', () {
    final recipe = Recipe.fromJson({
      ...json,
      'id': -1,
      'instructions': ['Chop the onion', 'Chop the carrot'],
      'stepActions': ['', 'grill'],
    });

    expect(actionFor(recipe, 0), CookAction.chop);
    expect(actionFor(recipe, 1), CookAction.grill);
  });

  test('timer minutes are found in a step', () {
    expect(minutesInStep('Bake for 12-15 minutes.'), 15);
    expect(minutesInStep('Simmer 10 min'), 10);
    expect(minutesInStep('Serve hot'), isNull);
  });
}