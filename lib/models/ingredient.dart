class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    this.category = 'Other',
    this.quantity = '1',
    this.expiryDate,
  });

  final String id;
  final String name;
  final String category;
  final String quantity;
  final DateTime? expiryDate;

  /// Days until expiry (negative = expired). Null if no date set.
  int? get daysUntilExpiry {
    final expiry = expiryDate;
    if (expiry == null) return null;
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(expiry.year, expiry.month, expiry.day);
    return b.difference(a).inDays;
  }

  bool get isExpired {
    final d = daysUntilExpiry;
    return d != null && d < 0;
  }

  bool get isExpiringSoon {
    final d = daysUntilExpiry;
    return d != null && d >= 0 && d <= 3;
  }

  /// Expires today (not already expired).
  bool get isExpiringToday {
    final d = daysUntilExpiry;
    return d != null && d == 0;
  }

  /// Parses leading number from quantity (e.g. "2", "1.5 kg").
  double? get quantityValue {
    final match = RegExp(r'([\d]+([.,]\d+)?)').firstMatch(quantity.trim());
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }

  bool get isLowStock {
    final v = quantityValue;
    if (v == null) return quantity.trim() == '1' || quantity.trim().isEmpty;
    return v <= 1;
  }

  factory Ingredient.fromMap(String id, Map<String, dynamic> data) {
    DateTime? expiry;
    final raw = data['expiryDate'];
    if (raw is String && raw.trim().isNotEmpty) {
      expiry = DateTime.tryParse(raw);
    } else if (raw is DateTime) {
      expiry = raw;
    }

    return Ingredient(
      id: id,
      name: (data['name'] as String?)?.trim() ?? '',
      category: (data['category'] as String?)?.trim().isNotEmpty == true
          ? data['category'] as String
          : 'Other',
      quantity: (data['quantity'] as String?)?.trim().isNotEmpty == true
          ? data['quantity'] as String
          : '1',
      expiryDate: expiry,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'category': category.trim(),
      'quantity': quantity.trim(),
      if (expiryDate != null)
        'expiryDate': DateTime(
          expiryDate!.year,
          expiryDate!.month,
          expiryDate!.day,
        ).toIso8601String(),
    };
  }

  Ingredient copyWith({
    String? id,
    String? name,
    String? category,
    String? quantity,
    DateTime? expiryDate,
    bool clearExpiry = false,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      expiryDate: clearExpiry ? null : (expiryDate ?? this.expiryDate),
    );
  }
}
