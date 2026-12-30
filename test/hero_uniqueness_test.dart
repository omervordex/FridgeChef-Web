import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'inactive indexed-stack branches do not share meal Hero tags',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: _HeroStackHarness(enableInactiveHeroes: false),
        ),
      );

      await tester.tap(find.text('Open recipe'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull);
      expect(find.text('Recipe detail'), findsOneWidget);
    },
  );

  testWidgets(
    'duplicate meal Hero tags in one subtree still fail without HeroMode',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: _HeroStackHarness(enableInactiveHeroes: true),
        ),
      );

      await tester.tap(find.text('Open recipe'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNotNull);
    },
  );
}

class _HeroStackHarness extends StatelessWidget {
  const _HeroStackHarness({required this.enableInactiveHeroes});

  final bool enableInactiveHeroes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: 0,
        children: [
          HeroMode(
            enabled: true,
            child: _HeroSource(label: 'Home', onOpen: () => _open(context)),
          ),
          HeroMode(
            enabled: enableInactiveHeroes,
            child: const _HeroSource(label: 'Discover'),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(
          body: Column(
            children: [
              Hero(
                tag: 'meal-hero-52993',
                child: SizedBox(width: 80, height: 80, child: Placeholder()),
              ),
              Text('Recipe detail'),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSource extends StatelessWidget {
  const _HeroSource({required this.label, this.onOpen});

  final String label;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Hero(
          tag: 'meal-hero-52993',
          child: const SizedBox(width: 80, height: 80, child: Placeholder()),
        ),
        Text(label),
        if (onOpen != null)
          TextButton(onPressed: onOpen, child: const Text('Open recipe')),
      ],
    );
  }
}
