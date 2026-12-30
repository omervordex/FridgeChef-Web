/// Parses recipe measures ("200g", "1 cup") and pantry qty strings.
class ParsedQuantity {
  const ParsedQuantity({this.value, this.unit});

  final double? value;
  final String? unit;

  bool get hasValue => value != null && value! > 0;
}

class QuantityParser {
  QuantityParser._();

  static const _unitAliases = <String, String>{
    'g': 'g',
    'gr': 'g',
    'gram': 'g',
    'grams': 'g',
    'kg': 'kg',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'ml': 'ml',
    'milliliter': 'ml',
    'milliliters': 'ml',
    'millilitre': 'ml',
    'millilitres': 'ml',
    'l': 'l',
    'liter': 'l',
    'liters': 'l',
    'litre': 'l',
    'litres': 'l',
    'tsp': 'tsp',
    'tsps': 'tsp',
    'teaspoon': 'tsp',
    'teaspoons': 'tsp',
    'tbsp': 'tbsp',
    'tbs': 'tbsp',
    'tbsps': 'tbsp',
    'tablespoon': 'tbsp',
    'tablespoons': 'tbsp',
    'cup': 'cup',
    'cups': 'cup',
    'oz': 'oz',
    'ounce': 'oz',
    'ounces': 'oz',
    'lb': 'lb',
    'lbs': 'lb',
    'pound': 'lb',
    'pounds': 'lb',
    'piece': 'pcs',
    'pieces': 'pcs',
    'pcs': 'pcs',
    'pc': 'pcs',
    'adet': 'pcs',
    'clove': 'pcs',
    'cloves': 'pcs',
    'slice': 'pcs',
    'slices': 'pcs',
    'can': 'pcs',
    'cans': 'pcs',
    'pack': 'pcs',
    'packs': 'pcs',
  };

  /// Mass / volume families for rough conversion to a base unit.
  static const _toGrams = <String, double>{
    'g': 1,
    'kg': 1000,
    'oz': 28.35,
    'lb': 453.6,
  };

  static const _toMl = <String, double>{
    'ml': 1,
    'l': 1000,
    'tsp': 5,
    'tbsp': 15,
    'cup': 240,
  };

  static ParsedQuantity parse(String raw) {
    final text = raw.trim().toLowerCase();
    if (text.isEmpty) return const ParsedQuantity();

    final match = RegExp(
      r'([\d]+(?:[.,]\d+)?)\s*([a-zA-Zğüşıöçİ]+)?',
    ).firstMatch(text);
    if (match == null) return const ParsedQuantity();

    final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    final unitRaw = match.group(2)?.trim().toLowerCase();
    final unit = unitRaw == null || unitRaw.isEmpty
        ? null
        : (_unitAliases[unitRaw] ?? unitRaw);

    return ParsedQuantity(value: value, unit: unit);
  }

  /// Returns how much of [needed] is covered by [have] (0–1+).
  /// 1.0 = fully covered; null = cannot compare (treat as name-only match).
  static double? coverageRatio(ParsedQuantity have, ParsedQuantity needed) {
    if (!needed.hasValue) return null;
    if (!have.hasValue) return null;

    final haveBase = _toBase(have);
    final needBase = _toBase(needed);
    if (haveBase == null || needBase == null) {
      // Same unit label or both unitless → compare raw numbers.
      if ((have.unit ?? '') == (needed.unit ?? '')) {
        return have.value! / needed.value!;
      }
      return null;
    }
    if (haveBase.$1 != needBase.$1) return null;
    if (needBase.$2 <= 0) return null;
    return haveBase.$2 / needBase.$2;
  }

  /// Deduct [needed] from pantry quantity string; returns new quantity string.
  static String deduct(String pantryQty, ParsedQuantity needed) {
    final have = parse(pantryQty);
    if (!have.hasValue) {
      return '0';
    }

    double remaining;
    String? unit = have.unit;

    if (!needed.hasValue) {
      remaining = (have.value! - 1).clamp(0, double.infinity);
    } else {
      final haveBase = _toBase(have);
      final needBase = _toBase(needed);
      if (haveBase != null &&
          needBase != null &&
          haveBase.$1 == needBase.$1) {
        final left = (haveBase.$2 - needBase.$2).clamp(0.0, double.infinity);
        remaining = _fromBase(haveBase.$1, left, prefer: have.unit);
        unit = have.unit ?? needed.unit;
      } else if ((have.unit ?? '') == (needed.unit ?? '')) {
        remaining =
            (have.value! - needed.value!).clamp(0.0, double.infinity);
      } else {
        remaining = (have.value! - 1).clamp(0.0, double.infinity);
      }
    }

    return format(remaining, unit);
  }

  static String format(double value, String? unit) {
    final rounded = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(value < 10 ? 1 : 0);
    if (unit == null || unit.isEmpty) return rounded;
    return '$rounded $unit';
  }

  /// (family, amountInBase) where family is 'mass' | 'vol' | 'count'
  static (String, double)? _toBase(ParsedQuantity q) {
    if (!q.hasValue) return null;
    final unit = q.unit;
    if (unit == null) return ('count', q.value!);
    if (_toGrams.containsKey(unit)) {
      return ('mass', q.value! * _toGrams[unit]!);
    }
    if (_toMl.containsKey(unit)) {
      return ('vol', q.value! * _toMl[unit]!);
    }
    if (unit == 'pcs') return ('count', q.value!);
    return null;
  }

  static double _fromBase(String family, double base, {String? prefer}) {
    if (prefer != null) {
      if (family == 'mass' && _toGrams.containsKey(prefer)) {
        return base / _toGrams[prefer]!;
      }
      if (family == 'vol' && _toMl.containsKey(prefer)) {
        return base / _toMl[prefer]!;
      }
    }
    return base;
  }
}
