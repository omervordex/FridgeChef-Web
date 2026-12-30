class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    this.checked = false,
    this.fromMealId,
    this.fromMealName,
    this.quantity,
    this.unit,
  });

  final String id;
  final String name;
  final bool checked;
  final String? fromMealId;
  final String? fromMealName;
  final String? quantity;
  final String? unit;

  String get quantityLabel {
    final qty = quantity?.trim() ?? '';
    final measure = unit?.trim() ?? '';
    if (qty.isEmpty) return measure;
    if (measure.isEmpty) return qty;
    return '$qty $measure';
  }

  ShoppingItem copyWith({
    String? id,
    String? name,
    bool? checked,
    String? fromMealId,
    String? fromMealName,
    String? quantity,
    String? unit,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      checked: checked ?? this.checked,
      fromMealId: fromMealId ?? this.fromMealId,
      fromMealName: fromMealName ?? this.fromMealName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'checked': checked,
        'fromMealId': fromMealId,
        'fromMealName': fromMealName,
        'quantity': quantity,
        'unit': unit,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      checked: json['checked'] as bool? ?? false,
      fromMealId: json['fromMealId'] as String?,
      fromMealName: json['fromMealName'] as String?,
      quantity: json['quantity'] as String?,
      unit: json['unit'] as String?,
    );
  }
}
