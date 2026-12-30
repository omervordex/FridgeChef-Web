import '../models/meal.dart';
import 'foodsjs_catalog.dart';

/// Central mapping from FridgeChef recipes to official FoodsJS kinds.
///
/// Screens must use [supports] / [forMeal] instead of hardcoding dish ids.
/// A match is a visual stand-in, not a claim that the generated dish is the
/// recipe photograph. Recipes without a reasonable visual match stay unmapped.
class FoodsJsRecipeMap {
  FoodsJsRecipeMap._();

  static const List<FoodsJsRecipeMapping> mappings = [
    FoodsJsRecipeMapping(
      mealIds: ['53151'],
      names: ['paella'],
      kind: 'paella',
      dishTitle: 'Paella',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53014'],
      names: ['pizza express margherita'],
      kind: 'pizza',
      dishTitle: 'Pizza Margherita',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52854'],
      names: ['pancakes'],
      kind: 'pancakes',
      dishTitle: 'Pancakes with maple syrup',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53575'],
      names: ['apple pie'],
      kind: 'applepie',
      dishTitle: 'Lattice apple pie',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52805'],
      names: ['lamb biryani'],
      kind: 'biryani',
      dishTitle: 'Biryani',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53269'],
      names: ['hummus'],
      kind: 'hummus',
      dishTitle: 'Hummus',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53191'],
      names: ['pad thai'],
      kind: 'padthai',
      dishTitle: 'Pad Thai',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53065'],
      names: ['sushi'],
      kind: 'nigiri',
      dishTitle: 'Nigiri sushi',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53266'],
      names: ['falafel'],
      kind: 'falafel',
      dishTitle: 'Falafel',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53238'],
      names: ['beef pho'],
      kind: 'pho',
      dishTitle: 'Pho',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52857'],
      names: ['pumpkin pie'],
      kind: 'pumpkinpie',
      dishTitle: 'Pumpkin pie',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53134'],
      names: ['empanadas'],
      kind: 'empanadas',
      dishTitle: 'Empanadas',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53317'],
      names: ['beef empanadas'],
      kind: 'empanadas',
      dishTitle: 'Empanadas',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53133'],
      names: ['asado'],
      kind: 'asado',
      dishTitle: 'Asado',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53138'],
      names: ['alfajores'],
      kind: 'alfajores',
      dishTitle: 'Alfajores',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53476'],
      names: ['brazilian cheese bread pao de queijo'],
      kind: 'paodequeijo',
      dishTitle: 'Pao de queijo',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53104'],
      names: ['lamingtons'],
      kind: 'lamingtons',
      dishTitle: 'Lamingtons',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53310'],
      names: ['challah'],
      kind: 'challah',
      dishTitle: 'Challah',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53411'],
      names: ['dolma japrak stuffed vine leaves'],
      kind: 'dolma',
      dishTitle: 'Stuffed vine leaves',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53435'],
      names: ['stuffed grape leaves'],
      kind: 'dolma',
      dishTitle: 'Stuffed vine leaves',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53078'],
      names: ['beetroot soup borscht'],
      kind: 'borscht',
      dishTitle: 'Ukrainian borscht',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53311'],
      names: ['borsch'],
      kind: 'borscht',
      dishTitle: 'Ukrainian borscht',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52988'],
      names: ['classic christmas pudding'],
      kind: 'plumpudding',
      dishTitle: 'Plum pudding with sweet sauce',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53443'],
      names: ['satee'],
      kind: 'satay',
      dishTitle: 'Satay with peanut sauce',
      approximate: false,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53019'],
      names: ['pierogi polish dumplings'],
      kind: 'pierogi',
      dishTitle: 'Pierogi with onions',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53296'],
      names: ['sauerkraut pierogi'],
      kind: 'pierogi',
      dishTitle: 'Pierogi with onions',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53314'],
      names: ['sauerkraut pierogii'],
      kind: 'pierogi',
      dishTitle: 'Pierogi with onions',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52785'],
      names: ['dal fry'],
      kind: 'dal',
      dishTitle: 'Dal',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52956'],
      names: ['chicken congee'],
      kind: 'congee',
      dishTitle: 'Congee with spring onions',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52843'],
      names: ['lamb tagine'],
      kind: 'tagine',
      dishTitle: 'Tagine with prunes',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53287'],
      names: [
        'tajine de poulet aux carottes et patates douces chicken and sweet potato tagine',
      ],
      kind: 'tagine',
      dishTitle: 'Tagine with prunes',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['52850'],
      names: ['chicken couscous'],
      kind: 'couscous',
      dishTitle: 'Couscous with seven vegetables',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53279'],
      names: ['baklava with spiced nuts ricotta chocolate'],
      kind: 'baklava',
      dishTitle: 'Baklava',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53386'],
      names: ['dutch apple pie'],
      kind: 'applepie',
      dishTitle: 'Lattice apple pie',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53514'],
      names: ['chilean empanada'],
      kind: 'empanadas',
      dishTitle: 'Empanadas',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53518'],
      names: ['empanadas fritas de queso'],
      kind: 'empanadas',
      dishTitle: 'Empanadas',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53040'],
      names: ['spring onion and prawn empanadas'],
      kind: 'empanadas',
      dishTitle: 'Empanadas',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53482'],
      names: ['black bean meat stew feijoada'],
      kind: 'feijoada',
      dishTitle: 'Feijoada',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53080'],
      names: ['blini pancakes'],
      kind: 'blini',
      dishTitle: 'Blini with caviar',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53015'],
      names: ['krispy kreme donut'],
      kind: 'donuts',
      dishTitle: 'Doughnuts',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53298'],
      names: ['polish doughnuts paczki'],
      kind: 'berliner',
      dishTitle: 'Berliner doughnuts',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53099'],
      names: ['aussie burgers'],
      kind: 'burger',
      dishTitle: 'Hamburger',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53013'],
      names: ['big mac'],
      kind: 'burger',
      dishTitle: 'Hamburger',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53262'],
      names: ['adana kebab'],
      kind: 'seekhkebab',
      dishTitle: 'Seekh kebab',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53026'],
      names: ['tamiya'],
      kind: 'falafel',
      dishTitle: 'Falafel',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53320'],
      names: ['chocolate alfajores'],
      kind: 'alfajores',
      dishTitle: 'Alfajores',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53321'],
      names: ['vanilla alfajores'],
      kind: 'alfajores',
      dishTitle: 'Alfajores',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53249'],
      names: ['turkey banh mi'],
      kind: 'banhmi',
      dishTitle: 'Banh mi',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53306'],
      names: ['pork rib bortsch'],
      kind: 'borscht',
      dishTitle: 'Ukrainian borscht',
      approximate: true,
    ),
    FoodsJsRecipeMapping(
      mealIds: ['53292'],
      names: ['piernik polish gingerbread'],
      kind: 'gingerbread',
      dishTitle: 'Gingerbread',
      approximate: true,
    ),
  ];

  static FoodsJsRecipeMapping? forMeal(Meal meal) {
    return forRecipe(id: meal.id, name: meal.name, category: meal.category);
  }

  static FoodsJsRecipeMapping? forRecipe({
    String? id,
    String? name,
    String? category,
  }) {
    final mealId = (id ?? '').trim();
    if (mealId.isNotEmpty) {
      for (final mapping in mappings) {
        if (mapping.mealIds.contains(mealId)) return _validated(mapping);
      }
    }

    final normalized = _normalize(name);
    if (normalized.isEmpty) return null;

    for (final mapping in mappings) {
      if (mapping.names.contains(normalized)) return _validated(mapping);
    }

    // Category is used only as a guard for names that would otherwise be
    // too broad, such as a dessert called Pancakes.
    final categoryKey = _normalize(category);
    if (normalized == 'pancakes' &&
        (categoryKey.isEmpty ||
            categoryKey == 'dessert' ||
            categoryKey == 'breakfast')) {
      return _validated(
        mappings.firstWhere((mapping) => mapping.kind == 'pancakes'),
      );
    }

    return null;
  }

  static bool supports(Meal meal) => forMeal(meal) != null;

  /// Validated mappings that can open the FoodsJS viewer.
  static List<FoodsJsRecipeMapping> get availableMappings => mappings
      .map(_validated)
      .whereType<FoodsJsRecipeMapping>()
      .toList(growable: false);

  static List<String> get mappedMealIds => [
        for (final mapping in availableMappings) ...mapping.mealIds,
      ];

  static bool supportsRecipe({
    String? id,
    String? name,
    String? category,
  }) {
    return forRecipe(id: id, name: name, category: category) != null;
  }

  static int get mappedRecipeCount =>
      mappings.fold<int>(0, (sum, mapping) => sum + mapping.mealIds.length);

  static int get exactMappingCount =>
      mappings.where((mapping) => !mapping.approximate).length;

  static int get approximateMappingCount =>
      mappings.where((mapping) => mapping.approximate).length;

  static int get matchedKindCount =>
      mappings.map((mapping) => mapping.kind).toSet().length;

  static FoodsJsRecipeMapping? _validated(FoodsJsRecipeMapping mapping) {
    if (!FoodsJsCatalog.isKnownKind(mapping.kind)) return null;
    return mapping;
  }

  static String _normalize(String? value) {
    final folded = StringBuffer();
    for (final rune in (value ?? '').toLowerCase().runes) {
      folded.write(_foldChar(String.fromCharCode(rune)));
    }
    return folded
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _foldChar(String char) {
    const folds = {
      'á': 'a',
      'à': 'a',
      'ä': 'a',
      'â': 'a',
      'ã': 'a',
      'å': 'a',
      'ă': 'a',
      'ą': 'a',
      'é': 'e',
      'è': 'e',
      'ë': 'e',
      'ê': 'e',
      'ę': 'e',
      'í': 'i',
      'ì': 'i',
      'ï': 'i',
      'î': 'i',
      'ı': 'i',
      'ó': 'o',
      'ò': 'o',
      'ö': 'o',
      'ô': 'o',
      'õ': 'o',
      'ơ': 'o',
      'ú': 'u',
      'ù': 'u',
      'ü': 'u',
      'û': 'u',
      'ư': 'u',
      'ñ': 'n',
      'ç': 'c',
      'ć': 'c',
      'ş': 's',
      'ś': 's',
      'ğ': 'g',
      'ý': 'y',
      'ł': 'l',
      'ž': 'z',
      'ź': 'z',
      'ż': 'z',
    };
    return folds[char] ?? char;
  }
}

class FoodsJsRecipeMapping {
  const FoodsJsRecipeMapping({
    required this.mealIds,
    required this.names,
    required this.kind,
    required this.dishTitle,
    required this.approximate,
  });

  final List<String> mealIds;
  final List<String> names;
  final String kind;
  final String dishTitle;
  final bool approximate;
}
