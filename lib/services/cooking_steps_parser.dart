/// Split recipe instructions into cookable steps + optional timer hints.
class CookingStep {
  const CookingStep({
    required this.index,
    required this.text,
    this.timerMinutes,
  });

  final int index;
  final String text;
  final int? timerMinutes;
}

class CookingStepsParser {
  CookingStepsParser._();

  static final _timerPattern = RegExp(
    r'(\d+)\s*(?:-\s*\d+\s*)?(?:minutes?|mins?|min\.?|dakika|dk\.?)',
    caseSensitive: false,
  );

  static final _namedStepPrefix = RegExp(
    r'^(?:step|adım|adim)\s*[:.\-–]?\s*\d+\s*[:.\-–)]?\s*',
    caseSensitive: false,
  );

  static final _numericStepPrefix = RegExp(r'^\d+\s*[:.\-–)]\s*');

  static final _stepLabelOnly = RegExp(
    r'^(?:(?:step|adım|adim)\s*[:.\-–]?\s*)?\d+\s*[:.\-–)]?\s*$',
    caseSensitive: false,
  );

  static final _servingMetadata = RegExp(
    r'^(?:'
    r'(?:serves|servings?|yield|makes|porsiyon)\s*[:.\-–]?\s*\d+\b.*|'
    r'\d+\s*(?:servings?|serves|porsiyon|kişilik|kisilik)\b.*|'
    r'(?:servings?|yield|porsiyon)\s*[:.\-–].*'
    r')$',
    caseSensitive: false,
  );

  /// True for serving/yield lines that are not cooking instructions.
  static bool isNonInstructionMetadata(String text) {
    final cleaned = displayText(text).trim();
    if (cleaned.isEmpty) return true;
    return _servingMetadata.hasMatch(cleaned);
  }

  /// Presentation text for a step. Original instruction content is preserved
  /// when stripping a prefix would leave the step empty.
  static String displayText(String text) {
    final original = text.trim();
    if (original.isEmpty) return original;
    var cleaned = original.replaceFirst(_namedStepPrefix, '').trim();
    cleaned = cleaned.replaceFirst(_numericStepPrefix, '').trim();
    cleaned = cleaned.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), '').trim();
    return cleaned.isEmpty ? original : cleaned;
  }

  static List<CookingStep> parse(String instructions) {
    final raw = instructions.trim();
    if (raw.isEmpty) return const [];

    var parts = raw
        .split(RegExp(r'\n+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.length <= 1) {
      parts = raw
          .split(RegExp(r'(?<=\.)\s+(?=[A-Z])'))
          .map((e) => e.trim())
          .where((e) => e.length > 8)
          .toList();
    }

    parts = parts
        .where((part) => !_stepLabelOnly.hasMatch(part))
        .where((part) => !isNonInstructionMetadata(part))
        .toList();

    if (parts.isEmpty) {
      if (isNonInstructionMetadata(raw)) return const [];
      return [
        CookingStep(
          index: 1,
          text: displayText(raw),
          timerMinutes: _timerOf(raw),
        ),
      ];
    }

    return [
      for (var i = 0; i < parts.length; i++)
        CookingStep(
          index: i + 1,
          text: displayText(parts[i]),
          timerMinutes: _timerOf(parts[i]),
        ),
    ];
  }

  static int? _timerOf(String text) {
    final m = _timerPattern.firstMatch(text);
    if (m == null) return null;
    final n = int.tryParse(m.group(1) ?? '');
    if (n == null || n <= 0 || n > 240) return null;
    return n;
  }
}
