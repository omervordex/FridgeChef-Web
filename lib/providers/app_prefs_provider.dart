import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/recipe_meta.dart';

class RecentRecipe {
  const RecentRecipe({
    required this.mealId,
    required this.mealName,
    required this.image,
    required this.viewedAt,
  });

  final String mealId;
  final String mealName;
  final String image;
  final DateTime viewedAt;

  Map<String, dynamic> toJson() => {
        'mealId': mealId,
        'mealName': mealName,
        'image': image,
        'viewedAt': viewedAt.toIso8601String(),
      };

  factory RecentRecipe.fromJson(Map<String, dynamic> json) {
    return RecentRecipe(
      mealId: json['mealId'] as String? ?? '',
      mealName: json['mealName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      viewedAt:
          DateTime.tryParse(json['viewedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class CookedRecipe {
  const CookedRecipe({
    required this.mealId,
    required this.mealName,
    required this.image,
    required this.cookedAt,
    this.rating = 0,
  });

  final String mealId;
  final String mealName;
  final String image;
  final DateTime cookedAt;
  final int rating;

  Map<String, dynamic> toJson() => {
        'mealId': mealId,
        'mealName': mealName,
        'image': image,
        'cookedAt': cookedAt.toIso8601String(),
        'rating': rating,
      };

  factory CookedRecipe.fromJson(Map<String, dynamic> json) {
    return CookedRecipe(
      mealId: json['mealId'] as String? ?? '',
      mealName: json['mealName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      cookedAt: DateTime.tryParse(json['cookedAt'] as String? ?? '') ??
          DateTime.now(),
      rating: (json['rating'] as num?)?.toInt() ?? 0,
    );
  }

  CookedRecipe copyWith({int? rating}) {
    return CookedRecipe(
      mealId: mealId,
      mealName: mealName,
      image: image,
      cookedAt: cookedAt,
      rating: rating ?? this.rating,
    );
  }
}

/// Local prefs: recent recipes, diet defaults, notifications, collections, usage.
class AppPrefsProvider extends ChangeNotifier {
  AppPrefsProvider() {
    _load();
  }

  static const _recentKey = 'fridgechef_recent_v1';
  static const _prefsKey = 'fridgechef_user_prefs_v1';
  static const _collectionsKey = 'fridgechef_collections_v1';
  static const _usageKey = 'fridgechef_fav_usage_v1';
  static const _cookedKey = 'fridgechef_cooked_v1';
  static const _ratingsKey = 'fridgechef_ratings_v1';

  List<RecentRecipe> _recent = [];
  List<CookedRecipe> _cooked = [];
  bool _notifyExpiry = true;
  bool _notifyPlan = true;
  bool _notifyLowStock = true;
  bool _defaultVegetarian = false;
  String _defaultArea = 'All';
  final Set<RecipeAllergen> _defaultExcludeAllergens = {};
  /// collection name → mealIds
  Map<String, List<String>> _collections = {};
  /// mealId → open count
  Map<String, int> _usage = {};
  /// mealId → cook count
  Map<String, int> _cookCounts = {};
  /// mealId → 1–5 stars
  Map<String, int> _ratings = {};
  bool _ready = false;

  List<RecentRecipe> get recent => List.unmodifiable(_recent);
  List<CookedRecipe> get cookedHistory => List.unmodifiable(_cooked);
  bool get ready => _ready;
  bool get notifyExpiry => _notifyExpiry;
  bool get notifyPlan => _notifyPlan;
  bool get notifyLowStock => _notifyLowStock;
  bool get defaultVegetarian => _defaultVegetarian;
  String get defaultArea => _defaultArea;
  Set<RecipeAllergen> get defaultExcludeAllergens =>
      Set.unmodifiable(_defaultExcludeAllergens);
  Map<String, List<String>> get collections =>
      Map.unmodifiable(_collections);
  List<String> get collectionNames =>
      (_collections.keys.toList()..sort());

  int usageFor(String mealId) => _usage[mealId] ?? 0;
  int cookCountFor(String mealId) => _cookCounts[mealId] ?? 0;
  int ratingFor(String mealId) => _ratings[mealId] ?? 0;

  int get recipesOpenedCount =>
      _usage.values.fold<int>(0, (sum, n) => sum + n);

  int get recipesCookedCount =>
      _cookCounts.values.fold<int>(0, (sum, n) => sum + n);

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final recentRaw = prefs.getString(_recentKey);
      if (recentRaw != null) {
        final list = jsonDecode(recentRaw) as List<dynamic>;
        _recent = list
            .map((e) => RecentRecipe.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final prefsRaw = prefs.getString(_prefsKey);
      if (prefsRaw != null) {
        final map = jsonDecode(prefsRaw) as Map<String, dynamic>;
        _notifyExpiry = map['notifyExpiry'] as bool? ?? true;
        _notifyPlan = map['notifyPlan'] as bool? ?? true;
        _notifyLowStock = map['notifyLowStock'] as bool? ?? true;
        _defaultVegetarian = map['defaultVegetarian'] as bool? ?? false;
        _defaultArea = map['defaultArea'] as String? ?? 'All';
        final allergens = map['defaultExcludeAllergens'];
        if (allergens is List) {
          _defaultExcludeAllergens.clear();
          for (final name in allergens) {
            for (final a in RecipeAllergen.values) {
              if (a.name == name.toString()) {
                _defaultExcludeAllergens.add(a);
              }
            }
          }
        }
      }
      final colRaw = prefs.getString(_collectionsKey);
      if (colRaw != null) {
        final map = jsonDecode(colRaw) as Map<String, dynamic>;
        _collections = map.map(
          (k, v) => MapEntry(
            k,
            (v as List<dynamic>).map((e) => e.toString()).toList(),
          ),
        );
      }
      final usageRaw = prefs.getString(_usageKey);
      if (usageRaw != null) {
        final map = jsonDecode(usageRaw) as Map<String, dynamic>;
        _usage = map.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
      final cookedRaw = prefs.getString(_cookedKey);
      if (cookedRaw != null) {
        final list = jsonDecode(cookedRaw) as List<dynamic>;
        _cooked = list
            .map((e) => CookedRecipe.fromJson(e as Map<String, dynamic>))
            .toList();
        _cookCounts = {};
        for (final c in _cooked) {
          _cookCounts[c.mealId] = (_cookCounts[c.mealId] ?? 0) + 1;
        }
      }
      final ratingsRaw = prefs.getString(_ratingsKey);
      if (ratingsRaw != null) {
        final map = jsonDecode(ratingsRaw) as Map<String, dynamic>;
        _ratings = map.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
    } catch (_) {
      // keep defaults
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _persistPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'notifyExpiry': _notifyExpiry,
        'notifyPlan': _notifyPlan,
        'notifyLowStock': _notifyLowStock,
        'defaultVegetarian': _defaultVegetarian,
        'defaultArea': _defaultArea,
        'defaultExcludeAllergens':
            _defaultExcludeAllergens.map((e) => e.name).toList(),
      }),
    );
  }

  Future<void> trackRecipeView({
    required String mealId,
    required String mealName,
    required String image,
  }) async {
    _recent.removeWhere((e) => e.mealId == mealId);
    _recent.insert(
      0,
      RecentRecipe(
        mealId: mealId,
        mealName: mealName,
        image: image,
        viewedAt: DateTime.now(),
      ),
    );
    if (_recent.length > 12) {
      _recent = _recent.take(12).toList();
    }
    _usage[mealId] = (_usage[mealId] ?? 0) + 1;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _recentKey,
      jsonEncode(_recent.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(_usageKey, jsonEncode(_usage));
  }

  Future<void> setNotifyExpiry(bool value) async {
    _notifyExpiry = value;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> setNotifyPlan(bool value) async {
    _notifyPlan = value;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> setNotifyLowStock(bool value) async {
    _notifyLowStock = value;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> setDefaultVegetarian(bool value) async {
    _defaultVegetarian = value;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> setDefaultArea(String area) async {
    final cleaned = area.trim().isEmpty ? 'All' : area.trim();
    if (_defaultArea == cleaned) return;
    _defaultArea = cleaned;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> toggleDefaultAllergen(RecipeAllergen allergen) async {
    if (_defaultExcludeAllergens.contains(allergen)) {
      _defaultExcludeAllergens.remove(allergen);
    } else {
      _defaultExcludeAllergens.add(allergen);
    }
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> createCollection(String name) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty || _collections.containsKey(cleaned)) return;
    _collections[cleaned] = [];
    notifyListeners();
    await _persistCollections();
  }

  Future<void> deleteCollection(String name) async {
    _collections.remove(name);
    notifyListeners();
    await _persistCollections();
  }

  Future<void> addToCollection(String collection, String mealId) async {
    final list = _collections.putIfAbsent(collection, () => []);
    if (!list.contains(mealId)) list.add(mealId);
    notifyListeners();
    await _persistCollections();
  }

  Future<void> removeFromCollection(String collection, String mealId) async {
    _collections[collection]?.remove(mealId);
    notifyListeners();
    await _persistCollections();
  }

  Future<void> _persistCollections() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_collectionsKey, jsonEncode(_collections));
  }

  Future<void> recordCook({
    required String mealId,
    required String mealName,
    required String image,
    int? rating,
  }) async {
    final stars = (rating ?? _ratings[mealId] ?? 0).clamp(0, 5);
    _cooked.insert(
      0,
      CookedRecipe(
        mealId: mealId,
        mealName: mealName,
        image: image,
        cookedAt: DateTime.now(),
        rating: stars,
      ),
    );
    if (_cooked.length > 40) {
      _cooked = _cooked.take(40).toList();
    }
    _cookCounts[mealId] = (_cookCounts[mealId] ?? 0) + 1;
    if (stars > 0) _ratings[mealId] = stars;
    notifyListeners();
    await _persistCooked();
    await _persistRatings();
  }

  Future<void> setRating(String mealId, int rating) async {
    final stars = rating.clamp(0, 5);
    if (stars <= 0) {
      _ratings.remove(mealId);
    } else {
      _ratings[mealId] = stars;
    }
    for (var i = 0; i < _cooked.length; i++) {
      if (_cooked[i].mealId == mealId) {
        _cooked[i] = _cooked[i].copyWith(rating: stars);
      }
    }
    notifyListeners();
    await _persistRatings();
    await _persistCooked();
  }

  Future<void> _persistCooked() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cookedKey,
      jsonEncode(_cooked.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistRatings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ratingsKey, jsonEncode(_ratings));
  }

  /// Apply diet defaults onto recipe provider filters.
  void applyDietDefaults(void Function({
    required bool vegetarian,
    required Set<RecipeAllergen> allergens,
  }) apply) {
    apply(
      vegetarian: _defaultVegetarian,
      allergens: Set.of(_defaultExcludeAllergens),
    );
  }
}
