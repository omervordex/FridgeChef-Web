import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteMeal {
  const FavoriteMeal({
    required this.mealId,
    required this.mealName,
    required this.image,
    required this.date,
    this.tags = const [],
  });

  final String mealId;
  final String mealName;
  final String image;
  final DateTime date;
  final List<String> tags;

  FavoriteMeal copyWith({
    String? mealId,
    String? mealName,
    String? image,
    DateTime? date,
    List<String>? tags,
  }) {
    return FavoriteMeal(
      mealId: mealId ?? this.mealId,
      mealName: mealName ?? this.mealName,
      image: image ?? this.image,
      date: date ?? this.date,
      tags: tags ?? this.tags,
    );
  }

  factory FavoriteMeal.fromMap(String mealId, Map<String, dynamic> data) {
    final rawDate = data['date'];
    late final DateTime date;
    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is String) {
      date = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else if (rawDate is DateTime) {
      date = rawDate;
    } else {
      date = DateTime.now();
    }

    final rawTags = data['tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    return FavoriteMeal(
      mealId: mealId,
      mealName: (data['mealName'] as String?) ?? '',
      image: (data['image'] as String?) ?? '',
      date: date,
      tags: tags,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'mealId': mealId,
      'mealName': mealName,
      'image': image,
      'date': Timestamp.fromDate(date),
      'tags': tags,
    };
  }
}
