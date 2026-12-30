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

    if (parts.isEmpty) {
      return [CookingStep(index: 1, text: raw, timerMinutes: _timerOf(raw))];
    }

    return [
      for (var i = 0; i < parts.length; i++)
        CookingStep(
          index: i + 1,
          text: parts[i].replaceFirst(RegExp(r'^\d+[\.\)]\s*'), ''),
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
