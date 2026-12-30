class MealPlanEntry {
  const MealPlanEntry({
    required this.id,
    required this.mealId,
    required this.mealName,
    required this.image,
    required this.date,
    this.slot = MealSlot.dinner,
  });

  final String id;
  final String mealId;
  final String mealName;
  final String image;
  final DateTime date;
  final MealSlot slot;

  MealPlanEntry copyWith({
    String? id,
    String? mealId,
    String? mealName,
    String? image,
    DateTime? date,
    MealSlot? slot,
  }) {
    return MealPlanEntry(
      id: id ?? this.id,
      mealId: mealId ?? this.mealId,
      mealName: mealName ?? this.mealName,
      image: image ?? this.image,
      date: date ?? this.date,
      slot: slot ?? this.slot,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mealId': mealId,
        'mealName': mealName,
        'image': image,
        'date': date.toIso8601String(),
        'slot': slot.name,
      };

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) {
    return MealPlanEntry(
      id: json['id'] as String? ?? '',
      mealId: json['mealId'] as String? ?? '',
      mealName: json['mealName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      slot: MealSlot.values.firstWhere(
        (e) => e.name == json['slot'],
        orElse: () => MealSlot.dinner,
      ),
    );
  }
}

enum MealSlot { breakfast, lunch, dinner }
