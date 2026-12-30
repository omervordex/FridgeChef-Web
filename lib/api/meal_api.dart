import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/meal.dart';

class MealApi {
  MealApi({http.Client? client}) : _client = client ?? http.Client();

  static const baseUrl = 'https://www.themealdb.com/api/json/v1/1';
  static const ingredientImageBase =
      'https://www.themealdb.com/images/ingredients';

  final http.Client _client;

  /// Small PNG used in pantry grids/chips.
  static String ingredientImageUrl(String name, {bool small = true}) {
    final cleaned = name.trim();
    final file = small ? '$cleaned-Small.png' : '$cleaned.png';
    return '$ingredientImageBase/${Uri.encodeComponent(file)}';
  }

  Future<Meal?> getRandomMeal() async {
    final data = await _get('/random.php');
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null || meals.isEmpty) return null;
    return Meal.fromJson(meals.first as Map<String, dynamic>);
  }

  Future<List<Meal>> searchByName(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final data = await _get('/search.php', {'s': q});
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null) return [];
    return meals
        .map((e) => Meal.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Meal>> filterByCategory(String category) async {
    final data = await _get('/filter.php', {'c': category});
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null) return [];
    return meals
        .map((e) => Meal.summaryFromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Meal>> filterByIngredient(String ingredient) async {
    final data = await _get('/filter.php', {'i': ingredient});
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null) return [];
    return meals
        .map((e) => Meal.summaryFromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Meal?> lookupById(String id) async {
    final data = await _get('/lookup.php', {'i': id});
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null || meals.isEmpty) return null;
    return Meal.fromJson(meals.first as Map<String, dynamic>);
  }

  /// All meals whose name starts with [letter] (full details).
  Future<List<Meal>> searchByFirstLetter(String letter) async {
    final ch = letter.trim();
    if (ch.isEmpty) return [];
    final data = await _get('/search.php', {'f': ch[0].toLowerCase()});
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null) return [];
    return meals
        .map((e) => Meal.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Meal>> filterByArea(String area) async {
    final data = await _get('/filter.php', {'a': area});
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null) return [];
    return meals
        .map((e) => Meal.summaryFromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Resolve summary meals to full detail, skipping failures / duplicates.
  Future<List<Meal>> lookupMany(
    Iterable<String> ids, {
    int limit = 24,
  }) async {
    final unique = <String>{};
    for (final id in ids) {
      if (id.isEmpty) continue;
      unique.add(id);
      if (unique.length >= limit) break;
    }
    if (unique.isEmpty) return [];

    final results = await Future.wait(
      unique.map((id) async {
        try {
          return await lookupById(id);
        } catch (_) {
          return null;
        }
      }),
    );
    return results.whereType<Meal>().toList();
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String>? query,
  ]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('TheMealDB error: ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
