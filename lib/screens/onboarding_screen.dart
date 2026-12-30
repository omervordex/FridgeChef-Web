import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../providers/theme_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.isLoggedIn});

  final bool isLoggedIn;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  final Set<String> _demoPicks = {};
  String? _demoResult;

  static const _demoIngredients = [
    'Chicken',
    'Tomato',
    'Onion',
    'Rice',
    'Garlic',
    'Egg',
  ];

  List<(IconData, String, String)> _infoPages(AppStrings s) => [
        (
          Icons.kitchen_outlined,
          s.onboarding1Title,
          s.onboarding1Body,
        ),
        (
          Icons.percent,
          s.onboarding2Title,
          s.onboarding2Body,
        ),
        (
          Icons.favorite_outline,
          s.onboarding3Title,
          s.onboarding3Body,
        ),
      ];

  Future<void> _finish() async {
    await OnboardingStore.markDone();
    if (!mounted) return;
    context.go(widget.isLoggedIn ? '/home' : '/login');
  }

  void _runDemo(AppStrings s) {
    if (_demoPicks.isEmpty) return;
    final score = (40 + _demoPicks.length * 12).clamp(45, 96);
    final name = _demoPicks.contains('Chicken')
        ? 'Chicken Stir Fry'
        : _demoPicks.contains('Egg')
            ? 'Tomato Omelette'
            : 'Veggie Rice Bowl';
    setState(() {
      _demoResult = s.onboardingDemoMatch(name, score);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final info = _infoPages(s);
    final totalPages = info.length + 1; // + interactive demo
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(s.skip),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: totalPages,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) {
                  if (index < info.length) {
                    final page = info[index];
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              page.$1,
                              size: 64,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            page.$2,
                            textAlign: TextAlign.center,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            page.$3,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Interactive demo page
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.onboardingDemoTitle,
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.onboardingDemoBody,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          s.onboardingDemoPick,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _demoIngredients.map((name) {
                            final selected = _demoPicks.contains(name);
                            return FilterChip(
                              selected: selected,
                              label: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 180),
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? colorScheme.onSecondaryContainer
                                      : colorScheme.onSurface,
                                ),
                                child: Text(name),
                              ),
                              onSelected: (value) {
                                setState(() {
                                  if (value) {
                                    _demoPicks.add(name);
                                  } else {
                                    _demoPicks.remove(name);
                                  }
                                  _demoResult = null;
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed:
                              _demoPicks.isEmpty ? null : () => _runDemo(s),
                          icon: const Icon(Icons.restaurant_menu_rounded),
                          label: Text(s.onboardingDemoSuggest),
                        ),
                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          child: _demoResult == null
                              ? const SizedBox.shrink()
                              : Card(
                                  key: ValueKey(_demoResult),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          colorScheme.primaryContainer,
                                      child: Icon(
                                        Icons.check_rounded,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                    title: Text(s.onboardingDemoResult),
                                    subtitle: Text(_demoResult!),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(totalPages, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: FilledButton(
                onPressed: () {
                  if (_page < totalPages - 1) {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOut,
                    );
                  } else {
                    _finish();
                  }
                },
                child: Text(
                  _page < totalPages - 1 ? s.next : s.getStarted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
