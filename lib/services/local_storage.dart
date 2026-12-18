import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/recipe.dart';

class LocalStorage {
  LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _darkKey = 'dark_mode';
  static const _favoritesKey = 'favorite_recipes';
  static const _feedKey = 'feed_cache_mealdb';
  static const _checksKey = 'pantry_checks';
  static const _myRecipesKey = 'my_recipes_';

  bool loadDarkMode() => _prefs.getBool(_darkKey) ?? false;

  Future<void> saveDarkMode(bool value) async {
    await _prefs.setBool(_darkKey, value);
  }

  List<Recipe> loadFavorites() => _readRecipes(_favoritesKey);

  Future<void> saveFavorites(List<Recipe> recipes) =>
      _writeRecipes(_favoritesKey, recipes);

  List<Recipe> loadMyRecipes(String owner) =>
      _readRecipes('$_myRecipesKey$owner');

  Future<void> saveMyRecipes(String owner, List<Recipe> recipes) =>
      _writeRecipes('$_myRecipesKey$owner', recipes);

  List<Recipe> loadFeedCache() => _readRecipes(_feedKey);

  Future<void> saveFeedCache(List<Recipe> recipes) =>
      _writeRecipes(_feedKey, recipes);

  Map<int, Set<int>> loadChecks() {
    final raw = _prefs.getString(_checksKey);
    if (raw == null) return {};

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map(
            (key, value) => MapEntry(
          int.parse(key),
          (value as List<dynamic>).map((e) => (e as num).toInt()).toSet(),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveChecks(Map<int, Set<int>> checks) async {
    await _prefs.setString(
      _checksKey,
      jsonEncode(
        checks.map((key, value) => MapEntry('$key', value.toList())),
      ),
    );
  }

  List<Recipe> _readRecipes(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeRecipes(String key, List<Recipe> recipes) async {
    await _prefs.setString(
      key,
      jsonEncode(recipes.map((recipe) => recipe.toJson()).toList()),
    );
  }
}