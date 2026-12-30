import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/foodsjs/foodsjs_catalog.dart';
import 'package:proje1/foodsjs/foodsjs_recipe_map.dart';
import 'package:proje1/models/meal.dart';

Meal _meal({
  required String id,
  required String name,
  String category = '',
}) {
  return Meal(
    id: id,
    name: name,
    category: category,
    area: '',
    instructions: '',
    thumbnail: '',
    ingredients: const [],
  );
}

void main() {
  test('maps a small set of FridgeChef recipes onto official FoodsJS kinds', () {
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53151', name: 'Paella'))?.kind, 'paella');
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '53014', name: 'Pizza Express Margherita'))?.kind,
      'pizza',
    );
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '52854', name: 'Pancakes'))?.kind, 'pancakes');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53575', name: 'Apple Pie'))?.kind, 'applepie');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '52805', name: 'Lamb Biryani'))?.kind, 'biryani');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53269', name: 'Hummus'))?.kind, 'hummus');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53191', name: 'Pad Thai'))?.kind, 'padthai');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53065', name: 'Sushi'))?.kind, 'nigiri');
  });

  test('adds only conservative extra mappings from the official catalog', () {
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53266', name: 'Falafel'))?.kind, 'falafel');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53238', name: 'Beef pho'))?.kind, 'pho');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '52857', name: 'Pumpkin Pie'))?.kind, 'pumpkinpie');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53134', name: 'Empanadas'))?.kind, 'empanadas');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53133', name: 'Asado'))?.kind, 'asado');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53411', name: 'Dolma Japrak Stuffed Vine Leaves'))?.kind, 'dolma');
    expect(FoodsJsRecipeMap.forMeal(_meal(id: '53078', name: 'Beetroot Soup (Borscht)'))?.kind, 'borscht');
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '53249', name: 'Turkey Bánh mì'))?.kind,
      'banhmi',
    );
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '53279', name: 'Baklava with spiced nuts, ricotta & chocolate'))
          ?.approximate,
      isTrue,
    );
  });

  test('does not invent a 3D dish for unsupported recipes', () {
    expect(
      FoodsJsRecipeMap.forMeal(
        _meal(id: '52772', name: 'Teriyaki Chicken Casserole', category: 'Chicken'),
      ),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(
        _meal(
          id: '53085',
          name: '15-minute chicken & halloumi burgers',
          category: 'Chicken',
        ),
      ),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '52855', name: 'Banana Pancakes')),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(
        _meal(id: '52942', name: 'Roast fennel and aubergine paella'),
      ),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '53330', name: 'Cassava pizza')),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '52872', name: 'Spanish Tortilla')),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '53071', name: 'Beef Asado')),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(_meal(id: '53250', name: 'Vegan banh mi')),
      isNull,
    );
    expect(
      FoodsJsRecipeMap.forMeal(
        _meal(id: '53230', name: 'Purple sprouting broccoli tempura with nuoc cham'),
      ),
      isNull,
    );
  });

  test('sushi is marked as an approximate nigiri visual', () {
    final mapping = FoodsJsRecipeMap.forMeal(_meal(id: '53065', name: 'Sushi'));
    expect(mapping, isNotNull);
    expect(mapping!.approximate, isTrue);
    expect(mapping.kind, 'nigiri');
  });

  test('every mapping uses a real FoodsJS kind from the official catalog', () {
    for (final mapping in FoodsJsRecipeMap.mappings) {
      expect(FoodsJsCatalog.isKnownKind(mapping.kind), isTrue, reason: mapping.kind);
    }
    expect(FoodsJsRecipeMap.mappedRecipeCount, 50);
    expect(FoodsJsRecipeMap.exactMappingCount, 22);
    expect(FoodsJsRecipeMap.approximateMappingCount, 28);
    expect(FoodsJsRecipeMap.matchedKindCount, 35);
  });
}
