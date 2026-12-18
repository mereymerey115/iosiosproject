import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/local_storage.dart';
import '../services/recipe_api.dart';

enum LoadStatus { loading, success, error }

class RecipeStore extends ChangeNotifier {
  RecipeStore({
    required RecipeApi api,
    required LocalStorage storage,
    required AuthService auth,
    UserProfile? user,
  })  : _api = api,
        _storage = storage,
        _auth = auth,
        _user = user,
        _isDark = storage.loadDarkMode(),
        _favorites = storage.loadFavorites(),
        _myRecipes = user == null ? <Recipe>[] : storage.loadMyRecipes(user.email),
        _checks = storage.loadChecks();

  final RecipeApi _api;
  final LocalStorage _storage;
  final AuthService _auth;

  UserProfile? _user;
  bool _authBusy = false;

  static const categories = [
    'All',
    'Chicken',
    'Beef',
    'Seafood',
    'Pasta',
    'Vegetarian',
    'Breakfast',
    'Dessert',
  ];

  bool _isDark;
  int _tab = 0;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  bool _offline = false;

  List<Recipe> _recipes = const [];
  String _query = '';
  String _category = 'All';

  List<Recipe> _favorites;
  List<Recipe> _myRecipes;
  Map<int, Set<int>> _checks;

  Map<int, Recipe> _details = {};
  final Set<int> _loadingDetails = {};
  final Map<int, String> _detailErrors = {};

  Timer? _debounce;
  int _requestId = 0;
  bool _disposed = false;

  UserProfile? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get authBusy => _authBusy;
  bool get hasAccount => _auth.hasAccount;
  String get savedEmail => _auth.savedProfile?.email ?? '';

  bool get isDark => _isDark;
  int get tab => _tab;
  LoadStatus get status => _status;
  String? get error => _error;
  bool get offline => _offline;
  String get query => _query;
  String get category => _category;

  List<Recipe> get recipes => List.unmodifiable(_recipes);
  List<Recipe> get favorites => List.unmodifiable(_favorites);
  List<Recipe> get myRecipes => List.unmodifiable(_myRecipes);

  List<Recipe> get featured => _recipes.take(5).toList();

  int get favoritesCount => _favorites.length;

  bool get isFiltered => _query.isNotEmpty || _category != 'All';

  Future<void> loadRecipes() async {
    final requestId = ++_requestId;

    _status = LoadStatus.loading;
    _error = null;
    _notify();

    try {
      List<Recipe> result;

      if (_query.isNotEmpty) {
        result = await _api.search(_query);

        if (_category != 'All') {
          result = result
              .where((recipe) =>
          recipe.category.toLowerCase() == _category.toLowerCase())
              .toList();
        }
      } else if (_category != 'All') {
        result = await _api.byCategory(_category);
      } else {
        result = await _api.fetchAll();
        await _storage.saveFeedCache(result);
      }

      if (requestId != _requestId) return;

      _recipes = result;
      _offline = false;
      _status = LoadStatus.success;
    } catch (e) {
      if (requestId != _requestId) return;

      final message =
      e is ApiException ? e.message : 'Something went wrong. Tap Retry.';

      final cached = _storage.loadFeedCache();

      if (!isFiltered && cached.isNotEmpty) {
        _recipes = cached;
        _offline = true;
        _status = LoadStatus.success;
        _error = message;
      } else {
        _status = LoadStatus.error;
        _error = message;
      }
    }

    _notify();
  }

  void onSearchChanged(String text) {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 450), () {
      final next = text.trim();
      if (next == _query) return;

      _query = next;
      loadRecipes();
    });
  }

  void selectCategory(String category) {
    if (category == _category) return;

    _category = category;
    loadRecipes();
  }

  Recipe? detailsFor(int id) => _details[id];
  bool isLoadingDetails(int id) => _loadingDetails.contains(id);
  String? detailsError(int id) => _detailErrors[id];

  Future<void> loadDetails(int id) async {
    if (_details.containsKey(id) || _loadingDetails.contains(id)) return;

    _loadingDetails.add(id);
    _detailErrors.remove(id);
    _notify();

    try {
      final full = await _api.fetchById(id);
      _details = {..._details, id: full};

      if (isFavorite(id)) {
        _favorites =
            _favorites.map((item) => item.id == id ? full : item).toList();
        await _storage.saveFavorites(_favorites);
      }
    } catch (e) {
      _detailErrors[id] = e is ApiException ? e.message : 'Could not load.';
    } finally {
      _loadingDetails.remove(id);
      _notify();
    }
  }

  Recipe best(Recipe recipe) {
    if (recipe.isMine) return myRecipeById(recipe.id) ?? recipe;
    if (!recipe.isPartial) return recipe;
    return _details[recipe.id] ??
        _favorites.firstWhere(
              (item) => item.id == recipe.id && !item.isPartial,
          orElse: () => recipe,
        );
  }

  Future<Recipe> findRecipe(int id) async {
    final known = _details[id];
    if (known != null) return known;

    for (final recipe in [..._myRecipes, ..._recipes, ..._favorites]) {
      if (recipe.id == id && !recipe.isPartial) return recipe;
    }

    return _api.fetchById(id);
  }

  void setTab(int index) {
    if (index == _tab) return;

    _tab = index;
    _notify();
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    _notify();
    await _storage.saveDarkMode(_isDark);
  }

  bool isFavorite(int id) => _favorites.any((recipe) => recipe.id == id);

  Future<void> toggleFavorite(Recipe recipe) async {
    _favorites = isFavorite(recipe.id)
        ? _favorites.where((item) => item.id != recipe.id).toList()
        : [best(recipe), ..._favorites];

    _notify();
    await _storage.saveFavorites(_favorites);
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String bio = '',
  }) async {
    await _runAuth(() async {
      final profile = await _auth.signUp(
        name: name,
        email: email,
        password: password,
        bio: bio,
      );
      _setUser(profile);
    });
  }

  Future<void> logIn(String email, String password) async {
    await _runAuth(() async {
      _setUser(await _auth.logIn(email, password));
    });
  }

  Future<void> logOut() async {
    await _auth.logOut();
    _user = null;
    _myRecipes = [];
    _notify();
  }

  Future<void> updateProfile({required String name, required String bio}) async {
    final current = _user;
    if (current == null) return;

    await _runAuth(() async {
      _user = await _auth.update(
        current.copyWith(name: name.trim(), bio: bio.trim()),
      );
    });
  }

  void _setUser(UserProfile profile) {
    _user = profile;
    _myRecipes = _storage.loadMyRecipes(profile.email);
  }

  Future<void> _runAuth(Future<void> Function() action) async {
    if (_authBusy) return;

    _authBusy = true;
    _notify();

    try {
      await action();
    } finally {
      _authBusy = false;
      _notify();
    }
  }

  int newLocalId() => -DateTime.now().millisecondsSinceEpoch;

  Recipe? myRecipeById(int id) {
    for (final recipe in _myRecipes) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  Future<void> saveMyRecipe(Recipe recipe) async {
    final owner = _user;
    if (owner == null) {
      throw const AuthException('Create a profile to add recipes.');
    }

    final exists = _myRecipes.any((item) => item.id == recipe.id);

    _myRecipes = exists
        ? _myRecipes
        .map((item) => item.id == recipe.id ? recipe : item)
        .toList()
        : [recipe, ..._myRecipes];

    _favorites = _favorites
        .map((item) => item.id == recipe.id ? recipe : item)
        .toList();

    _notify();
    await _storage.saveMyRecipes(owner.email, _myRecipes);
    await _storage.saveFavorites(_favorites);
  }

  Future<void> deleteMyRecipe(int id) async {
    final owner = _user;
    if (owner == null) return;

    _myRecipes = _myRecipes.where((item) => item.id != id).toList();
    _favorites = _favorites.where((item) => item.id != id).toList();
    _checks = Map.of(_checks)..remove(id);

    _notify();
    await _storage.saveMyRecipes(owner.email, _myRecipes);
    await _storage.saveFavorites(_favorites);
    await _storage.saveChecks(_checks);
  }

  bool hasIngredient(int recipeId, int index) =>
      _checks[recipeId]?.contains(index) ?? false;

  int readyCount(int recipeId) => _checks[recipeId]?.length ?? 0;

  Future<void> toggleIngredient(int recipeId, int index) async {
    final updated = Set<int>.of(_checks[recipeId] ?? const <int>{});

    if (!updated.remove(index)) updated.add(index);

    _checks = {..._checks, recipeId: updated};
    _notify();
    await _storage.saveChecks(_checks);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}