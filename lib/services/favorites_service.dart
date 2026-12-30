import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/favorite_meal.dart';

/// Firestore favorites: users/{userId}/favorites/{mealId}
class FavoritesService {
  FavoritesService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _ref(String userId) {
    return _db.collection('users').doc(userId).collection('favorites');
  }

  Stream<List<FavoriteMeal>> watchFavorites(String userId) {
    return _ref(userId).snapshots().map((snapshot) {
      final items = snapshot.docs
          .map((doc) => FavoriteMeal.fromMap(doc.id, doc.data()))
          .toList();
      items.sort((a, b) => b.date.compareTo(a.date));
      return items;
    });
  }

  Future<void> addFavorite({
    required String userId,
    required FavoriteMeal favorite,
  }) {
    return _ref(userId).doc(favorite.mealId).set(favorite.toMap());
  }

  Future<void> removeFavorite({
    required String userId,
    required String mealId,
  }) {
    return _ref(userId).doc(mealId).delete();
  }
}
