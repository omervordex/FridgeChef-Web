import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ingredient.dart';

/// Firestore pantry CRUD: users/{userId}/pantry/{ingredientId}
class PantryService {
  PantryService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _pantryRef(String userId) {
    return _db.collection('users').doc(userId).collection('pantry');
  }

  Stream<List<Ingredient>> watchPantry(String userId) {
    return _pantryRef(userId).snapshots().map((snapshot) {
      final items = snapshot.docs
          .map((doc) => Ingredient.fromMap(doc.id, doc.data()))
          .toList();
      items.sort(_compareExpiryFirst);
      return items;
    });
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

    final data = <String, dynamic>{
      'name': cleaned,
      'category': category.trim().isEmpty ? 'Other' : category.trim(),
      'quantity': quantity.trim().isEmpty ? '1' : quantity.trim(),
    };
    if (expiryDate != null) {
      data['expiryDate'] = DateTime(
        expiryDate.year,
        expiryDate.month,
        expiryDate.day,
      ).toIso8601String();
    }

    await _pantryRef(userId).add(data);
  }

  Future<void> updateIngredient({
    required String userId,
    required Ingredient ingredient,
  }) {
    final data = ingredient.toMap();
    if (ingredient.expiryDate == null) {
      data['expiryDate'] = FieldValue.delete();
    }
    return _pantryRef(userId).doc(ingredient.id).set(data, SetOptions(merge: true));
  }

  Future<void> deleteIngredient({
    required String userId,
    required String ingredientId,
  }) {
    return _pantryRef(userId).doc(ingredientId).delete();
  }

  Future<void> deleteIngredients({
    required String userId,
    required List<String> ingredientIds,
  }) async {
    if (ingredientIds.isEmpty) return;

    for (var i = 0; i < ingredientIds.length; i += 450) {
      final chunk = ingredientIds.skip(i).take(450);
      final batch = _db.batch();
      for (final id in chunk) {
        batch.delete(_pantryRef(userId).doc(id));
      }
      await batch.commit();
    }
  }

  static int _compareExpiryFirst(Ingredient a, Ingredient b) {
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
  }
}
