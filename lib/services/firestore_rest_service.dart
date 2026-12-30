import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../firebase_options.dart';
import '../models/favorite_meal.dart';
import '../models/ingredient.dart';
import 'auth_service.dart';

/// Firestore REST access for macOS desktop auth sessions (no native Auth user).
class FirestoreRestService {
  FirestoreRestService({
    AuthService? authService,
    http.Client? client,
  })  : _auth = authService ?? AuthService.instance,
        _client = client ?? http.Client();

  final AuthService _auth;
  final http.Client _client;

  String get _projectId => DefaultFirebaseOptions.macos.projectId;

  Uri _collection(String userId, String name) {
    return Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$_projectId/'
      'databases/(default)/documents/users/$userId/$name',
    );
  }

  Uri _document(String userId, String collection, String id) {
    return Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$_projectId/'
      'databases/(default)/documents/users/$userId/$collection/$id',
    );
  }

  Future<Map<String, String>> _headers() async {
    final token = await _auth.getIdToken();
    if (token == null) {
      throw StateError('Not logged in');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Stream<List<Ingredient>> watchPantry(String userId) async* {
    yield await listPantry(userId);
    yield* Stream.periodic(const Duration(seconds: 3)).asyncMap((_) {
      return listPantry(userId);
    });
  }

  Future<List<Ingredient>> listPantry(String userId) async {
    final response = await _client.get(
      _collection(userId, 'pantry'),
      headers: await _headers(),
    );
    final docs = _documents(response);
    final items = docs
        .map((doc) {
          final id = doc['name']!.split('/').last;
          final fields = (doc['fields'] as Map<String, dynamic>?) ?? {};
          return Ingredient.fromMap(id, {
            'name': _stringField(fields, 'name'),
            'category': _stringField(fields, 'category', fallback: 'Other'),
            'quantity': _stringField(fields, 'quantity', fallback: '1'),
            'expiryDate': _stringField(fields, 'expiryDate', fallback: ''),
          });
        })
        .toList();
    items.sort((a, b) {
      final ad = a.daysUntilExpiry;
      final bd = b.daysUntilExpiry;
      if (ad == null && bd == null) {
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      if (ad == null) return 1;
      if (bd == null) return -1;
      final cmp = ad.compareTo(bd);
      if (cmp != 0) return cmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  Future<void> addIngredient({
    required String userId,
    required String name,
    String category = 'Other',
    String quantity = '1',
    DateTime? expiryDate,
  }) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;

    final fields = <String, dynamic>{
      'name': {'stringValue': cleaned},
      'category': {
        'stringValue': category.trim().isEmpty ? 'Other' : category.trim(),
      },
      'quantity': {
        'stringValue': quantity.trim().isEmpty ? '1' : quantity.trim(),
      },
    };
    if (expiryDate != null) {
      fields['expiryDate'] = {
        'stringValue': DateTime(
          expiryDate.year,
          expiryDate.month,
          expiryDate.day,
        ).toIso8601String(),
      };
    }

    final response = await _client.post(
      _collection(userId, 'pantry'),
      headers: await _headers(),
      body: jsonEncode({'fields': fields}),
    );
    _ensureOk(response);
  }

  Future<void> updateIngredient({
    required String userId,
    required Ingredient ingredient,
  }) async {
    final fields = <String, dynamic>{
      'name': {'stringValue': ingredient.name},
      'category': {'stringValue': ingredient.category},
      'quantity': {'stringValue': ingredient.quantity},
      'expiryDate': ingredient.expiryDate == null
          ? {'nullValue': null}
          : {
              'stringValue': DateTime(
                ingredient.expiryDate!.year,
                ingredient.expiryDate!.month,
                ingredient.expiryDate!.day,
              ).toIso8601String(),
            },
    };

    final uri = _document(userId, 'pantry', ingredient.id).replace(
      queryParameters: const {
        'updateMask.fieldPaths': 'name',
      },
    );
    // Multiple updateMask params
    final fullUri = Uri.parse(
      '${uri.scheme}://${uri.host}${uri.path}'
      '?updateMask.fieldPaths=name'
      '&updateMask.fieldPaths=category'
      '&updateMask.fieldPaths=quantity'
      '&updateMask.fieldPaths=expiryDate',
    );

    final response = await _client.patch(
      fullUri,
      headers: await _headers(),
      body: jsonEncode({'fields': fields}),
    );
    _ensureOk(response);
  }

  Future<void> deleteIngredient({
    required String userId,
    required String ingredientId,
  }) async {
    final response = await _client.delete(
      _document(userId, 'pantry', ingredientId),
      headers: await _headers(),
    );
    _ensureOk(response);
  }

  Future<void> deleteIngredients({
    required String userId,
    required List<String> ingredientIds,
  }) async {
    for (final id in ingredientIds) {
      await deleteIngredient(userId: userId, ingredientId: id);
    }
  }

  Stream<List<FavoriteMeal>> watchFavorites(String userId) async* {
    yield await listFavorites(userId);
    yield* Stream.periodic(const Duration(seconds: 3)).asyncMap((_) {
      return listFavorites(userId);
    });
  }

  Future<List<FavoriteMeal>> listFavorites(String userId) async {
    final response = await _client.get(
      _collection(userId, 'favorites'),
      headers: await _headers(),
    );
    final docs = _documents(response);
    final items = docs.map((doc) {
      final id = doc['name']!.split('/').last;
      final fields = (doc['fields'] as Map<String, dynamic>?) ?? {};
      return FavoriteMeal.fromMap(id, {
        'mealId': _stringField(fields, 'mealId', fallback: id),
        'mealName': _stringField(fields, 'mealName'),
        'image': _stringField(fields, 'image'),
        'date': _stringField(fields, 'date'),
      });
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  Future<void> addFavorite({
    required String userId,
    required FavoriteMeal favorite,
  }) async {
    final response = await _client.patch(
      _document(userId, 'favorites', favorite.mealId),
      headers: await _headers(),
      body: jsonEncode({
        'fields': {
          'mealId': {'stringValue': favorite.mealId},
          'mealName': {'stringValue': favorite.mealName},
          'image': {'stringValue': favorite.image},
          'date': {'stringValue': favorite.date.toIso8601String()},
        },
      }),
    );
    _ensureOk(response);
  }

  Future<void> removeFavorite({
    required String userId,
    required String mealId,
  }) async {
    final response = await _client.delete(
      _document(userId, 'favorites', mealId),
      headers: await _headers(),
    );
    _ensureOk(response);
  }

  List<Map<String, dynamic>> _documents(http.Response response) {
    if (response.statusCode == 404) return [];
    _ensureOk(response);
    if (response.body.isEmpty) return [];
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    final docs = map['documents'];
    if (docs is! List) return [];
    return docs.whereType<Map<String, dynamic>>().toList();
  }

  void _ensureOk(http.Response response) {
    if (response.statusCode >= 400) {
      throw StateError('Firestore REST error (${response.statusCode}): ${response.body}');
    }
  }

  String _stringField(
    Map<String, dynamic> fields,
    String key, {
    String fallback = '',
  }) {
    final value = fields[key];
    if (value is Map && value['stringValue'] != null) {
      return value['stringValue'].toString();
    }
    return fallback;
  }
}
