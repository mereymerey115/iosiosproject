import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/recipe.dart';

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class RecipeApi {
  RecipeApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _base = 'https://www.themealdb.com/api/json/v1/1';
  static const _timeout = Duration(seconds: 12);

  Future<List<Recipe>> fetchAll() {
    return _getList(Uri.parse('$_base/search.php?s='));
  }

  Future<List<Recipe>> search(String query) {
    return _getList(
      Uri.parse('$_base/search.php').replace(queryParameters: {'s': query}),
    );
  }

  Future<List<Recipe>> byCategory(String category) {
    return _getList(
      Uri.parse('$_base/filter.php').replace(
        queryParameters: {'c': category},
      ),
      category: category,
    );
  }

  Future<Recipe> fetchById(int id) async {
    final list = await _getList(Uri.parse('$_base/lookup.php?i=$id'));
    if (list.isEmpty) throw const ApiException('Recipe not found.');
    return list.first;
  }

  Future<List<Recipe>> _getList(Uri uri, {String category = ''}) async {
    final data = await _get(uri) as Map<String, dynamic>;

    final meals = data['meals'] as List<dynamic>? ?? const [];

    return meals
        .map((item) => Recipe.fromMealDb(
      item as Map<String, dynamic>,
      category: category,
    ))
        .toList();
  }

  Future<dynamic> _get(Uri uri) async {
    try {
      final response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw ApiException(
          'Server error (${response.statusCode}). Please try again.',
        );
      }

      return jsonDecode(response.body);
    } on SocketException {
      throw const ApiException(
        'No internet connection. Check your network and tap Retry.',
      );
    } on TimeoutException {
      throw const ApiException('The server is too slow. Tap Retry.');
    } on http.ClientException {
      throw const ApiException('Network error. Tap Retry.');
    } on FormatException {
      throw const ApiException('The server sent broken data.');
    }
  }
}