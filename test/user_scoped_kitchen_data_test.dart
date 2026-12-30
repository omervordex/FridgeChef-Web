import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/models/meal.dart';
import 'package:proje1/models/meal_plan_entry.dart';
import 'package:proje1/providers/meal_plan_provider.dart';
import 'package:proje1/providers/shopping_list_provider.dart';
import 'package:proje1/services/user_scoped_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _meal = Meal(
  id: '52772',
  name: 'Soup',
  category: 'Soup',
  area: '',
  instructions: '',
  thumbnail: '',
  ingredients: [MealIngredient(name: 'Onion', measure: '1')],
);

Future<void> _untilReady(bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!ready()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('provider did not finish loading');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('user A loads their own meal plan and user B cannot see it', () async {
    final userA = MealPlanProvider(userId: 'user-a');
    await _untilReady(() => userA.ready);
    await userA.addMeal(meal: _meal, date: DateTime(2026, 12, 30));
    expect(userA.entries.single.mealName, 'Soup');

    final reloadedA = MealPlanProvider(userId: 'user-a');
    await _untilReady(() => reloadedA.ready);
    expect(reloadedA.entries.single.mealName, 'Soup');

    final userB = MealPlanProvider(userId: 'user-b');
    await _untilReady(() => userB.ready);
    expect(userB.entries, isEmpty);

    userA.dispose();
    reloadedA.dispose();
    userB.dispose();
  });

  test('user A loads their own shopping list and user B cannot see it',
      () async {
    final userA = ShoppingListProvider(userId: 'user-a');
    await _untilReady(() => userA.ready);
    await userA.addItem(name: 'Milk', quantity: '1', unit: 'L');

    final reloadedA = ShoppingListProvider(userId: 'user-a');
    await _untilReady(() => reloadedA.ready);
    expect(reloadedA.items.single.name, 'Milk');

    final userB = ShoppingListProvider(userId: 'user-b');
    await _untilReady(() => userB.ready);
    expect(userB.items, isEmpty);

    userA.dispose();
    reloadedA.dispose();
    userB.dispose();
  });

  test('logout clears the previous user and switching loads the new account',
      () async {
    final plan = MealPlanProvider(userId: 'user-a');
    final shopping = ShoppingListProvider(userId: 'user-a');
    await _untilReady(() => plan.ready && shopping.ready);

    await plan.addMeal(meal: _meal, date: DateTime(2026, 12, 30));
    await shopping.addItem(name: 'Rice', quantity: '500', unit: 'g');

    await plan.bindUser(null);
    await shopping.bindUser(null);
    expect(plan.entries, isEmpty);
    expect(shopping.items, isEmpty);
    expect(plan.userId, isNull);
    expect(shopping.userId, isNull);

    await plan.bindUser('user-b');
    await shopping.bindUser('user-b');
    expect(plan.entries, isEmpty);
    expect(shopping.items, isEmpty);

    await plan.addMeal(
      meal: const Meal(
        id: '2',
        name: 'Salad',
        category: '',
        area: '',
        instructions: '',
        thumbnail: '',
        ingredients: [],
      ),
      date: DateTime(2026, 12, 31),
    );
    await shopping.addItem(name: 'Tomato');

    await plan.bindUser('user-a');
    await shopping.bindUser('user-a');
    expect(plan.entries.single.mealName, 'Soup');
    expect(shopping.items.single.name, 'Rice');

    await plan.bindUser('user-b');
    await shopping.bindUser('user-b');
    expect(plan.entries.single.mealName, 'Salad');
    expect(shopping.items.single.name, 'Tomato');

    plan.dispose();
    shopping.dispose();
  });

  test('legacy shared data is preserved and not copied to every account',
      () async {
    final legacyPlan = jsonEncode([
      MealPlanEntry(
        id: 'legacy-plan',
        mealId: '9',
        mealName: 'Legacy stew',
        image: '',
        date: DateTime(2026, 1, 1),
        slot: MealSlot.dinner,
      ).toJson(),
    ]);
    final legacyShopping = jsonEncode([
      {
        'id': 'legacy-shop',
        'name': 'Legacy beans',
        'checked': false,
      },
    ]);
    SharedPreferences.setMockInitialValues({
      UserScopedPrefs.legacyMealPlanKey: legacyPlan,
      UserScopedPrefs.legacyShoppingKey: legacyShopping,
    });

    final userAPlan = MealPlanProvider(userId: 'user-a');
    final userAShopping = ShoppingListProvider(userId: 'user-a');
    await _untilReady(() => userAPlan.ready && userAShopping.ready);
    expect(userAPlan.entries.single.mealName, 'Legacy stew');
    expect(userAShopping.items.single.name, 'Legacy beans');

    final userBPlan = MealPlanProvider(userId: 'user-b');
    final userBShopping = ShoppingListProvider(userId: 'user-b');
    await _untilReady(() => userBPlan.ready && userBShopping.ready);
    expect(userBPlan.entries, isEmpty);
    expect(userBShopping.items, isEmpty);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UserScopedPrefs.legacyMealPlanKey), legacyPlan);
    expect(prefs.getString(UserScopedPrefs.legacyShoppingKey), legacyShopping);
    expect(
      prefs.getString(UserScopedPrefs.mealPlanMigratedToKey),
      'user-a',
    );
    expect(
      prefs.getString(UserScopedPrefs.shoppingMigratedToKey),
      'user-a',
    );

    userAPlan.dispose();
    userAShopping.dispose();
    userBPlan.dispose();
    userBShopping.dispose();
  });

  test('add, edit, remove, and reload still persist for the signed-in user',
      () async {
    final plan = MealPlanProvider(userId: 'user-a');
    final shopping = ShoppingListProvider(userId: 'user-a');
    await _untilReady(() => plan.ready && shopping.ready);

    final day = DateTime(2026, 12, 30);
    await plan.addMeal(meal: _meal, date: day, slot: MealSlot.lunch);
    await plan.moveEntry(
      id: plan.entries.single.id,
      toDay: day,
      slot: MealSlot.dinner,
    );
    await plan.remove(plan.entries.single.id);
    await plan.addMeal(meal: _meal, date: day);

    await shopping.addItem(name: 'Eggs', quantity: '6', unit: 'pcs');
    final id = shopping.items.single.id;
    await shopping.toggle(id);
    await shopping.remove(id);
    await shopping.addItem(name: 'Eggs', quantity: '12', unit: 'pcs');

    final reloadedPlan = MealPlanProvider(userId: 'user-a');
    final reloadedShopping = ShoppingListProvider(userId: 'user-a');
    await _untilReady(() => reloadedPlan.ready && reloadedShopping.ready);

    expect(reloadedPlan.entries.single.slot, MealSlot.dinner);
    expect(reloadedShopping.items.single.quantity, '12');
    expect(reloadedShopping.items.single.checked, isFalse);

    plan.dispose();
    shopping.dispose();
    reloadedPlan.dispose();
    reloadedShopping.dispose();
  });
}
