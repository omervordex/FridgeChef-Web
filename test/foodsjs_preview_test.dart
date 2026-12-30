import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/screens/foodsjs_preview_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('isolated FoodsJS preview keeps dish switching without a canvas',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(),
        child: const MaterialApp(
          home: FoodsJsPreviewScreen(usePlatformView: false),
        ),
      ),
    );

    expect(find.text('FoodsJS preview'), findsOneWidget);
    expect(find.text('FoodsJS viewer placeholder'), findsOneWidget);
    expect(find.text('Lamb with mint sauce'), findsWidgets);

    await tester.tap(find.text('Nigiri sushi'));
    await tester.pump();

    expect(find.text('Nigiri sushi'), findsWidgets);
    expect(
      find.text(
        'A small nigiri board from the FoodsJS catalogue, built as procedural geometry.',
      ),
      findsOneWidget,
    );
  });
}
