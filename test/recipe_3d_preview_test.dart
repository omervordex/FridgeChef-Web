import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/screens/recipe_3d_preview_screen.dart';

void main() {
  testWidgets('isolated 3D preview keeps model switching without a WebView',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Recipe3DPreviewScreen(usePlatformView: false),
      ),
    );

    expect(find.text('3D recipe preview'), findsOneWidget);
    expect(find.text('3D viewer placeholder'), findsOneWidget);
    expect(find.text('Plated dish'), findsOneWidget);

    await tester.tap(find.text('Bowl meal'));
    await tester.pump();

    expect(find.text('Bowl meal'), findsOneWidget);
  });
}
