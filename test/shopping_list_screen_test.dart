import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/providers/shopping_list_provider.dart';
import 'package:proje1/screens/shopping_list_screen.dart';
import 'package:proje1/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpShopping(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ShoppingListProvider(userId: 'test-user'),
        ),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const ShoppingListScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows empty state and add form', (tester) async {
    await _pumpShopping(tester);

    expect(find.text('Shopping list'), findsOneWidget);
    expect(find.text('List is empty'), findsOneWidget);
    expect(find.text('Add ingredient'), findsOneWidget);
  });

  testWidgets('manually adds, purchases, unmarks, and removes an item',
      (tester) async {
    await _pumpShopping(tester);
    final shopping = tester
        .element(find.byType(ShoppingListScreen))
        .read<ShoppingListProvider>();

    await tester.enterText(find.byType(TextField).at(0), 'Tomato');
    await tester.enterText(find.byType(TextField).at(1), '3');
    await tester.enterText(find.byType(TextField).at(2), 'pcs');
    await tester.tap(find.text('Add ingredient'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tomato'), findsOneWidget);
    expect(find.text('3 pcs'), findsOneWidget);
    expect(find.text('Added: Tomato'), findsOneWidget);
    expect(shopping.items, hasLength(1));

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(shopping.items.single.checked, isTrue);
    expect(find.text('1 purchased'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(shopping.items.single.checked, isFalse);

    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pump();
    await tester.tap(find.byTooltip('Remove'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(shopping.items, isEmpty);
    expect(find.text('List is empty'), findsOneWidget);
    expect(find.text('Removed from the list'), findsOneWidget);
  });

  testWidgets('rejects a duplicate unchecked ingredient', (tester) async {
    await _pumpShopping(tester);

    await tester.enterText(find.byType(TextField).at(0), 'Onion');
    await tester.tap(find.text('Add ingredient'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'onion');
    await tester.tap(find.text('Add ingredient'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final shopping = tester
        .element(find.byType(ShoppingListScreen))
        .read<ShoppingListProvider>();
    expect(shopping.items, hasLength(1));
    expect(find.text('This ingredient is already on the list.'), findsOneWidget);
  });

  testWidgets('keeps a compact add form on a mobile viewport', (tester) async {
    await _pumpShopping(tester, size: const Size(390, 844));

    expect(find.text('Shopping list'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Add ingredient'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
