import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/models/meal.dart';
import 'package:proje1/models/shopping_item.dart';
import 'package:proje1/providers/shopping_list_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ShoppingListProvider> _readyProvider() async {
  final provider = ShoppingListProvider(userId: 'test-user');
  while (!provider.ready) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return provider;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('adds names with measures and skips unchecked duplicates', () async {
    final shopping = await _readyProvider();
    const meal = Meal(
      id: '1',
      name: 'Soup',
      category: '',
      area: '',
      instructions: '',
      thumbnail: '',
      ingredients: [
        MealIngredient(name: 'Onion', measure: '2 cups'),
        MealIngredient(name: 'Salt', measure: '1 tsp'),
      ],
    );

    final first = await shopping.addNames(
      ['Onion', 'Salt'],
      fromMealId: meal.id,
      fromMealName: meal.name,
      measures: ShoppingListProvider.measuresForMeal(meal, ['Onion', 'Salt']),
    );
    final second = await shopping.addNames(['onion', 'Salt']);

    expect(first, 2);
    expect(second, 0);
    expect(shopping.items, hasLength(2));
    expect(shopping.items.first.quantity, '2 cups');
    expect(shopping.items.first.fromMealName, 'Soup');
  });

  test('restores a purchased duplicate instead of adding a second row',
      () async {
    final shopping = await _readyProvider();
    await shopping.addItem(name: 'Milk', quantity: '1', unit: 'L');
    await shopping.toggle(shopping.items.single.id);

    final restored = await shopping.addNames(['Milk']);

    expect(restored, 1);
    expect(shopping.items, hasLength(1));
    expect(shopping.items.single.checked, isFalse);
    expect(shopping.items.single.quantityLabel, '1 L');
  });

  test('toggles purchased state and removes items', () async {
    final shopping = await _readyProvider();
    await shopping.addItem(name: 'Eggs', quantity: '6', unit: 'pcs');
    final id = shopping.items.single.id;

    await shopping.toggle(id);
    expect(shopping.items.single.checked, isTrue);
    expect(shopping.uncheckedCount, 0);

    await shopping.toggle(id);
    expect(shopping.items.single.checked, isFalse);

    await shopping.remove(id);
    expect(shopping.items, isEmpty);
  });

  test('persists quantity and unit across provider reloads', () async {
    final shopping = await _readyProvider();
    await shopping.addItem(name: 'Rice', quantity: '500', unit: 'g');
    await shopping.toggle(shopping.items.single.id);

    final reloaded = await _readyProvider();
    expect(reloaded.items, hasLength(1));
    expect(reloaded.items.single.name, 'Rice');
    expect(reloaded.items.single.quantity, '500');
    expect(reloaded.items.single.unit, 'g');
    expect(reloaded.items.single.checked, isTrue);
  });

  test('loads legacy shopping items without quantity fields', () {
    final item = ShoppingItem.fromJson({
      'id': 'legacy',
      'name': 'Tomato',
      'checked': false,
      'fromMealId': '9',
      'fromMealName': 'Salad',
    });

    expect(item.quantity, isNull);
    expect(item.unit, isNull);
    expect(item.quantityLabel, isEmpty);
    expect(item.toJson()['name'], 'Tomato');
  });
}
