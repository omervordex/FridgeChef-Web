import 'dart:convert';
import 'dart:io';

/// Desktop/mobile VM: read GEMINI_API_KEY from env or dart_defines.local.json.
String? readGeminiKeyFromEnvironment() {
  final key = Platform.environment['GEMINI_API_KEY']?.trim() ?? '';
  return key.isEmpty ? null : key;
}

Future<String?> readGeminiKeyFromLocalDefines() async {
  final explicit = Platform.environment['FRIDGECHEF_DEFINES']?.trim();
  final candidates = <String>[
    if (explicit != null && explicit.isNotEmpty) explicit,
    'dart_defines.local.json',
    '../dart_defines.local.json',
  ];

  void addAncestors(Directory start, int maxDepth) {
    var dir = start;
    for (var i = 0; i < maxDepth; i++) {
      candidates.add('${dir.path}/dart_defines.local.json');
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
  }

  addAncestors(Directory.current, 10);

  // flutter run macOS often resolves from the .app binary path.
  try {
    addAncestors(File(Platform.resolvedExecutable).parent, 12);
  } catch (_) {}

  final seen = <String>{};
  for (final path in candidates) {
    if (!seen.add(path)) continue;
    final file = File(path);
    if (!await file.exists()) continue;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) continue;
      final key = (decoded['GEMINI_API_KEY'] ?? '').toString().trim();
      if (key.isNotEmpty) return key;
    } catch (_) {
      // Try next candidate.
    }
  }
  return null;
}
