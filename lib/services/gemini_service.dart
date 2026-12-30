import 'dart:convert';
import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';

import 'local_defines_io.dart'
    if (dart.library.html) 'local_defines_stub.dart';

class GeminiTurn {
  const GeminiTurn({required this.text, required this.isUser});
  final String text;
  final bool isUser;
}

class GeminiService {
  GeminiService._();
  static final instance = GeminiService._();

  static const _compileTimeApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static String _runtimeApiKey = '';

  /// Effective API key: compile-time define, then runtime fallback.
  static String get _apiKey {
    final compileTime = _compileTimeApiKey.trim();
    if (compileTime.isNotEmpty) return compileTime;
    return _runtimeApiKey.trim();
  }

  /// Models verified for new AI Studio keys (2026).
  static const _models = [
    'gemini-3.5-flash',
    'gemini-3.1-flash-lite',
    'gemini-flash-latest',
    'gemini-flash-lite-latest',
  ];

  /// Prefer lite models first for live camera latency.
  static const _liveModels = [
    'gemini-flash-lite-latest',
    'gemini-3.1-flash-lite',
    'gemini-flash-latest',
  ];

  static const _systemPrompt =
      'You are FridgeChef AI, a friendly cooking assistant. '
      'You help users find recipes, suggest ingredient substitutions, '
      'give cooking tips, and answer food-related questions. '
      'Keep answers concise and practical. '
      'If the user writes in Turkish, reply in Turkish. '
      'If the user writes in English, reply in English. '
      'Use emojis sparingly for a friendly tone.';

  static const _visionSystemPrompt =
      'You are a grocery / food ingredient vision detector. '
      'Identify visible food products accurately. '
      'Always answer with valid JSON only — no markdown, no prose.';

  /// Loads key from --dart-define, env, or dart_defines.local.json (desktop).
  Future<void> ensureInitialized() async {
    if (_apiKey.isNotEmpty) return;

    final fromEnv = readGeminiKeyFromEnvironment();
    if (fromEnv != null && fromEnv.isNotEmpty) {
      _runtimeApiKey = fromEnv;
      return;
    }

    final fromFile = await readGeminiKeyFromLocalDefines();
    if (fromFile != null && fromFile.isNotEmpty) {
      _runtimeApiKey = fromFile;
    }
  }

  void _ensureApiKey() {
    if (_apiKey.isEmpty) {
      throw GeminiConfigException(
        'Missing GEMINI_API_KEY. Add it to dart_defines.local.json '
        'or run with --dart-define-from-file=dart_defines.local.json',
      );
    }
  }

  GenerativeModel _modelFor(
    String modelName, {
    String? systemInstruction,
    GenerationConfig? generationConfig,
  }) {
    _ensureApiKey();
    return GenerativeModel(
      model: modelName,
      apiKey: _apiKey,
      systemInstruction: Content.text(systemInstruction ?? _systemPrompt),
      generationConfig: generationConfig,
    );
  }

  GenerativeModel _visionModelFor(String modelName, {bool live = false}) {
    return _modelFor(
      modelName,
      systemInstruction: _visionSystemPrompt,
      generationConfig: GenerationConfig(
        temperature: live ? 0.1 : 0.2,
        // Live needs a short JSON array only — keep tokens low for speed.
        maxOutputTokens: live ? 192 : 512,
        responseMimeType: 'application/json',
      ),
    );
  }

  /// Fallback if a model rejects JSON mime type.
  GenerativeModel _visionModelPlainFor(String modelName) {
    return _modelFor(
      modelName,
      systemInstruction: _visionSystemPrompt,
      generationConfig: GenerationConfig(
        temperature: 0.2,
        maxOutputTokens: 512,
      ),
    );
  }

  bool _isRetryableError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('quota') ||
        text.contains('rate limit') ||
        text.contains('resource_exhausted') ||
        text.contains('limit: 0') ||
        text.contains('not found') ||
        text.contains('not supported') ||
        text.contains('no longer available') ||
        text.contains('api key not valid');
  }

  Never _rethrowAsFriendly(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('api key not valid')) {
      throw GeminiConfigException(
        'Invalid GEMINI_API_KEY. Copy the full key from Google AI Studio (including AQ. prefix).',
      );
    }
    if (text.contains('quota') ||
        text.contains('rate limit') ||
        text.contains('resource_exhausted') ||
        text.contains('limit: 0')) {
      throw GeminiQuotaException(original: error.toString());
    }
    throw GeminiRequestException(original: error.toString());
  }

  List<Content> _buildContents({
    required List<GeminiTurn> history,
    required String message,
  }) {
    return [
      for (final turn in history)
        turn.isUser
            ? Content.text(turn.text)
            : Content.model([TextPart(turn.text)]),
      Content.text(message),
    ];
  }

  Future<T> _withModelFallback<T>(
    Future<T> Function(GenerativeModel model) action, {
    GenerativeModel Function(String modelName)? modelBuilder,
    List<String>? models,
  }) async {
    Object? lastError;
    final build = modelBuilder ?? _modelFor;
    final modelNames = models ?? _models;

    for (final modelName in modelNames) {
      try {
        return await action(build(modelName));
      } catch (e) {
        lastError = e;
        if (!_isRetryableError(e)) {
          _rethrowAsFriendly(e);
        }
      }
    }

    _rethrowAsFriendly(lastError ?? 'All Gemini models failed');
  }

  Future<String> sendConversation({
    required List<GeminiTurn> history,
    required String message,
  }) async {
    final contents = _buildContents(history: history, message: message);

    return _withModelFallback((model) async {
      final response = await model.generateContent(contents);
      return response.text ?? '';
    });
  }

  /// Identifies pantry ingredients visible in a photo using Gemini Vision.
  /// Returns catalog ingredient names (English) that match the image.
  ///
  /// When [liveCamera] is true, uses faster lite models and a prompt tuned
  /// for webcam / phone stills (supports multiple items in one frame).
  Future<List<String>> identifyIngredientsFromImage({
    required Uint8List imageBytes,
    required String mimeType,
    required List<String> catalogNames,
    bool liveCamera = false,
  }) async {
    if (catalogNames.isEmpty) return [];

    final safeMime = _normalizeMimeType(mimeType);
    final catalogList = catalogNames.join(', ');
    final prompt = liveCamera
        ? 'Live camera frame. List EVERY distinct food ingredient clearly '
            'visible (one item or many on a table / in hand / on a shelf). '
            'Ignore hands, tables, background, and brand logos. '
            'Map each to the CLOSEST catalog name: [$catalogList]. '
            'Return a JSON string array only, up to 12 items, e.g. '
            '["Tomato","Onion","Egg"]. Empty frame → [].'
        : 'Look carefully at this photo of food / grocery products. '
            'List every fruit, vegetable, meat, dairy, grain, spice, or packaged '
            'food item that is clearly visible (including items held close to camera). '
            'Map each item to the CLOSEST name from this catalog '
            '(use the catalog spelling even for plurals/synonyms/Turkish labels): '
            '[$catalogList]. '
            'Return a JSON array of strings, e.g. ["Tomato","Onion"]. '
            'Include items you are reasonably confident about. '
            'If nothing matches, return [].';

    final text = await _withModelFallback(
      (model) async {
        final response = await model.generateContent([
          Content.multi([
            DataPart(safeMime, imageBytes),
            TextPart(prompt),
          ]),
        ]);
        return response.text ?? '[]';
      },
      modelBuilder: (name) => _visionModelFor(name, live: liveCamera),
      models: liveCamera ? _liveModels : _models,
    );

    final parsed = _parseIngredientList(text, catalogNames);
    if (parsed.isNotEmpty || liveCamera) return parsed;

    // Still-photo only: retry without forced JSON mime when mapping failed.
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed == '[]') return parsed;

    final retryText = await _withModelFallback(
      (model) async {
        final response = await model.generateContent([
          Content.multi([
            DataPart(safeMime, imageBytes),
            TextPart(prompt),
          ]),
        ]);
        return response.text ?? '[]';
      },
      modelBuilder: _visionModelPlainFor,
    );

    return _parseIngredientList(retryText, catalogNames);
  }

  /// Detects ingredients (+ optional qty) from a receipt or fridge photo.
  Future<List<Map<String, String>>> importPantryFromPhoto({
    required Uint8List imageBytes,
    required String mimeType,
    required List<String> catalogNames,
  }) async {
    final safeMime = _normalizeMimeType(mimeType);
    final catalogList = catalogNames.take(180).join(', ');
    final prompt =
        'You extract grocery / pantry items from a receipt OR fridge photo. '
        'Return a JSON array of objects with keys: '
        '"name" (string), "quantity" (string like "2", "500 g", "1 L"), '
        '"category" (one of: Vegetable, Fruit, Meat, Dairy, Grain, Spice, Other). '
        'Prefer names from this catalog when close: [$catalogList]. '
        'If the image is a receipt, read product lines; ignore prices and store names. '
        'If fridge/pantry photo, list clearly visible foods. '
        'Max 25 items.';

    final text = await _withModelFallback(
      (model) async {
        final response = await model.generateContent([
          Content.multi([
            DataPart(safeMime, imageBytes),
            TextPart(prompt),
          ]),
        ]);
        return response.text ?? '[]';
      },
      modelBuilder: _visionModelFor,
    );

    return _parseImportList(text, catalogNames);
  }

  String _normalizeMimeType(String mimeType) {
    final lower = mimeType.toLowerCase().trim();
    if (lower == 'image/jpg') return 'image/jpeg';
    if (lower == 'image/heic' || lower == 'image/heif') {
      // Camera/gallery picks are usually re-encoded; treat as jpeg for API.
      return 'image/jpeg';
    }
    if (lower.startsWith('image/')) return lower;
    return 'image/jpeg';
  }

  String _stripJsonFences(String raw) {
    var jsonText = raw.trim();
    if (jsonText.startsWith('```')) {
      jsonText = jsonText
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    // Some models wrap the array in an object.
    final arrayStart = jsonText.indexOf('[');
    final arrayEnd = jsonText.lastIndexOf(']');
    if (arrayStart >= 0 && arrayEnd > arrayStart) {
      jsonText = jsonText.substring(arrayStart, arrayEnd + 1);
    }
    return jsonText;
  }

  /// Maps a free-form label to the closest catalog name.
  String? _matchCatalogName(
    String raw,
    Map<String, String> catalogByLower,
  ) {
    final key = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (key.isEmpty) return null;

    final exact = catalogByLower[key];
    if (exact != null) return exact;

    // Common plural / spelling variants.
    for (final candidate in <String>{
      key,
      if (key.endsWith('ies') && key.length > 3)
        '${key.substring(0, key.length - 3)}y',
      if (key.endsWith('oes') && key.length > 3)
        key.substring(0, key.length - 2),
      if (key.endsWith('es') && key.length > 3)
        key.substring(0, key.length - 2),
      if (key.endsWith('s') && key.length > 2) key.substring(0, key.length - 1),
    }) {
      final hit = catalogByLower[candidate];
      if (hit != null) return hit;
    }

    // Synonyms / Turkish grocery labels → English catalog.
    const aliases = <String, String>{
      'domates': 'tomato',
      'cherry tomato': 'cherry tomato',
      'kiraz domates': 'cherry tomato',
      'soğan': 'onion',
      'sogan': 'onion',
      'sarımsak': 'garlic',
      'sarimsak': 'garlic',
      'patates': 'potato',
      'havuç': 'carrot',
      'havuc': 'carrot',
      'biber': 'bell pepper',
      'yeşil biber': 'bell pepper',
      'yesil biber': 'bell pepper',
      'kırmızı biber': 'red pepper',
      'kirmizi biber': 'red pepper',
      'green pepper': 'bell pepper',
      'red bell pepper': 'red pepper',
      'capsicum': 'bell pepper',
      'marul': 'lettuce',
      'salatalık': 'cucumber',
      'salatalik': 'cucumber',
      'brokoli': 'broccoli',
      'ıspanak': 'spinach',
      'ispanak': 'spinach',
      'mantar': 'mushroom',
      'mısır': 'corn',
      'misir': 'corn',
      'kabak': 'zucchini',
      'patlıcan': 'eggplant',
      'patlican': 'eggplant',
      'aubergine': 'eggplant',
      'elma': 'apple',
      'muz': 'banana',
      'portakal': 'orange',
      'limon': 'lemon',
      'çilek': 'strawberry',
      'cilek': 'strawberry',
      'üzüm': 'grapes',
      'uzum': 'grapes',
      'yumurta': 'egg',
      'eggs': 'egg',
      'süt': 'milk',
      'sut': 'milk',
      'peynir': 'cheese',
      'tereyağı': 'butter',
      'tereyagi': 'butter',
      'yoğurt': 'yogurt',
      'yogurt': 'yogurt',
      'pirinç': 'rice',
      'pirinc': 'rice',
      'makarna': 'pasta',
      'ekmek': 'bread',
      'tavuk': 'chicken',
      'et': 'beef',
      'dana': 'beef',
      'kıyma': 'minced beef',
      'kiyma': 'minced beef',
      'ground beef': 'minced beef',
      'bal': 'honey',
      'zeytinyağı': 'olive oil',
      'zeytinyagi': 'olive oil',
      'tomatoes': 'tomato',
      'onions': 'onion',
      'potatoes': 'potato',
      'carrots': 'carrot',
      'mushrooms': 'mushroom',
      'grapes': 'grapes',
    };

    final aliasTarget = aliases[key];
    if (aliasTarget != null) {
      final hit = catalogByLower[aliasTarget];
      if (hit != null) return hit;
    }

    // Contained-name match (prefer longest catalog key).
    String? best;
    var bestLen = 0;
    for (final entry in catalogByLower.entries) {
      final catalogKey = entry.key;
      if (catalogKey.length < 3) continue;
      final contained =
          key.contains(catalogKey) || catalogKey.contains(key);
      if (!contained) continue;
      if (catalogKey.length > bestLen) {
        best = entry.value;
        bestLen = catalogKey.length;
      }
    }
    return best;
  }

  List<Map<String, String>> _parseImportList(
    String raw,
    List<String> catalogNames,
  ) {
    final catalogByLower = {
      for (final name in catalogNames) name.toLowerCase(): name,
    };

    try {
      final decoded = jsonDecode(_stripJsonFences(raw));
      if (decoded is! List) return [];
      final out = <Map<String, String>>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final rawName = (item['name'] ?? '').toString().trim();
        if (rawName.isEmpty) continue;
        final name =
            _matchCatalogName(rawName, catalogByLower) ?? rawName;
        final qty = (item['quantity'] ?? '1').toString().trim();
        final category = (item['category'] ?? 'Other').toString().trim();
        out.add({
          'name': name,
          'quantity': qty.isEmpty ? '1' : qty,
          'category': category.isEmpty ? 'Other' : category,
        });
      }
      return out;
    } catch (_) {
      final names = _parseIngredientList(raw, catalogNames);
      return [
        for (final n in names)
          {'name': n, 'quantity': '1', 'category': 'Other'},
      ];
    }
  }

  List<String> _parseIngredientList(String raw, List<String> catalogNames) {
    final catalogByLower = {
      for (final name in catalogNames) name.toLowerCase(): name,
    };

    try {
      final decoded = jsonDecode(_stripJsonFences(raw));
      if (decoded is! List) return [];

      final matched = <String>{};
      for (final item in decoded) {
        final rawName = switch (item) {
          final String s => s,
          final Map m => (m['name'] ?? m['ingredient'] ?? '').toString(),
          _ => item.toString(),
        };
        final name = _matchCatalogName(rawName, catalogByLower);
        if (name != null) matched.add(name);
      }
      return matched.toList();
    } catch (_) {
      final matches = <String>{};
      final lower = raw.toLowerCase();
      for (final entry in catalogByLower.entries) {
        if (entry.key.length >= 3 && lower.contains(entry.key)) {
          matches.add(entry.value);
        }
      }
      return matches.toList();
    }
  }

  Future<String> suggestRecipesFromIngredients(
    List<String> ingredients, {
    bool turkish = false,
  }) async {
    final lang = turkish ? 'Turkish' : 'English';
    final prompt =
        'I have these ingredients: ${ingredients.join(", ")}. '
        'Suggest 3 easy recipes I can make with them. '
        'For each recipe give a name, brief ingredient list, and short steps. '
        'Reply in $lang.';

    return _withModelFallback((model) async {
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? '';
    });
  }
}

class GeminiConfigException implements Exception {
  GeminiConfigException(this.message);
  final String message;

  @override
  String toString() => message;
}

class GeminiQuotaException implements Exception {
  GeminiQuotaException({required this.original});
  final String original;

  @override
  String toString() => original;
}

class GeminiRequestException implements Exception {
  GeminiRequestException({required this.original});
  final String original;

  @override
  String toString() => original;
}
