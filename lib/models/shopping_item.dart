class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    this.checked = false,
    this.fromMealId,
    this.fromMealName,
  });

  final String id;
  final String name;
  final bool checked;
  final String? fromMealId;
  final String? fromMealName;

  ShoppingItem copyWith({
    String? id,
    String? name,
    bool? checked,
    String? fromMealId,
    String? fromMealName,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      checked: checked ?? this.checked,
      fromMealId: fromMealId ?? this.fromMealId,
      fromMealName: fromMealName ?? this.fromMealName,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'checked': checked,
        'fromMealId': fromMealId,
        'fromMealName': fromMealName,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      checked: json['checked'] as bool? ?? false,
      fromMealId: json['fromMealId'] as String?,
      fromMealName: json['fromMealName'] as String?,
    );
  }
}
