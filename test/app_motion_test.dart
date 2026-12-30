import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proje1/theme/app_motion.dart';
import 'package:proje1/widgets/app_motion_widgets.dart';

void main() {
  testWidgets('content switch keeps the latest child visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppContentSwitch(
          identity: 'home',
          child: Text('Dashboard'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: AppContentSwitch(
          identity: 'pantry',
          child: Text('Pantry'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pantry'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Pantry'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
  });

  testWidgets('reduced motion skips entrance delay', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: AppFadeIn(
            delay: Duration(milliseconds: 400),
            child: Text('Ready'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Ready'), findsOneWidget);
    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(AppFadeIn),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, 1);
  });

  testWidgets('overlay style disables animation when requested', (tester) async {
    late AnimationStyle style;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            style = AppMotion.overlayStyle(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(style.duration, Duration.zero);
  });
}
