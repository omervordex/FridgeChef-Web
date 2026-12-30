import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../services/cooking_steps_parser.dart';
import '../services/pantry_consume_service.dart';

class CookModeScreen extends StatefulWidget {
  const CookModeScreen({super.key, required this.meal});

  final Meal meal;

  @override
  State<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends State<CookModeScreen> {
  late final List<CookingStep> _steps;
  int _index = 0;
  final Set<int> _done = {};
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _timerRunning = false;
  bool _finishing = false;
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    _steps = CookingStepsParser.parse(widget.meal.instructions);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer(int minutes) {
    _timer?.cancel();
    setState(() {
      _remainingSeconds = minutes * 60;
      _timerRunning = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _remainingSeconds = 0;
          _timerRunning = false;
        });
        HapticFeedback.heavyImpact();
        if (!mounted) return;
        final s = AppStrings.read(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.timerDone)),
        );
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    setState(() {
      _timerRunning = false;
      _remainingSeconds = 0;
    });
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _finishCooking() async {
    if (_finishing) return;
    setState(() => _finishing = true);

    final s = AppStrings.read(context);
    final pantry = context.read<PantryProvider>();
    final plan = PantryConsumeService.plan(
      meal: widget.meal,
      pantry: pantry.items,
    );

    final confirm = await showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(s.consumeTitle),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.consumeBody),
                    const SizedBox(height: 12),
                    Text(
                      s.rateRecipe,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setLocal(() => _rating = i),
                            icon: Icon(
                              i <= _rating
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: Colors.amber.shade700,
                            ),
                          ),
                      ],
                    ),
                    if (plan.idToQty.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        s.stockConsumed,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      for (final line in plan.lines.where((e) => e.deducted))
                        Text(
                          '• ${line.pantryItem!.name}: '
                          '${line.pantryItem!.quantity} → ${line.newQuantity}'
                          '${line.usedSubstitute ? ' (${s.substituted})' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                    if (plan.missingForShopping.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        '${s.missing}: ${plan.missingForShopping.take(6).join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, 'skip'),
                  child: Text(s.skipConsume),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, 'consume'),
                  child: Text(s.confirmConsume),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted) return;

    if (confirm == 'consume') {
      await pantry.updateManyQuantities(plan.idToQty);
      final toRemove = <String>[];
      for (final entry in plan.idToQty.entries) {
        final qty = entry.value.trim();
        final num = double.tryParse(qty.split(RegExp(r'\s+')).first) ?? -1;
        if (qty == '0' || num == 0) toRemove.add(entry.key);
      }
      if (toRemove.isNotEmpty) {
        await pantry.removeMany(toRemove);
      }
      if (!mounted) return;
      if (plan.missingForShopping.isNotEmpty) {
        await context.read<ShoppingListProvider>().addNames(
              plan.missingForShopping,
              fromMealId: widget.meal.id,
              fromMealName: widget.meal.name,
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.consumedSummary(
              plan.deductedCount,
              plan.missingForShopping.length,
            ),
          ),
        ),
      );
    }

    if (!mounted) return;
    await context.read<AppPrefsProvider>().recordCook(
          mealId: widget.meal.id,
          mealName: widget.meal.name,
          image: widget.meal.thumbnail,
          rating: _rating > 0 ? _rating : null,
        );

    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(s.cookMode)),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(child: SingleChildScrollView(child: Text(widget.meal.instructions))),
              FilledButton(
                onPressed: _finishing ? null : _finishCooking,
                child: Text(s.finishCooking),
              ),
            ],
          ),
        ),
      );
    }

    final step = _steps[_index];
    final progress = (_done.length) / _steps.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.cookMode),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 6,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.meal.name,
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.stepOf(_index + 1, _steps.length),
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Text(
                      step.text,
                      style: textTheme.titleLarge?.copyWith(
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_timerRunning || step.timerMinutes != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_rounded, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _timerRunning
                            ? _formatTime(_remainingSeconds)
                            : s.minutesShort(step.timerMinutes ?? 0),
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (_timerRunning)
                      TextButton(onPressed: _stopTimer, child: Text(s.cancel))
                    else if (step.timerMinutes != null)
                      FilledButton(
                        onPressed: () => _startTimer(step.timerMinutes!),
                        child: Text(s.startTimer),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _index == 0
                        ? null
                        : () => setState(() => _index -= 1),
                    child: Text(s.prevStep),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: _finishing
                        ? null
                        : () {
                            setState(() => _done.add(step.index));
                            if (_index < _steps.length - 1) {
                              setState(() => _index += 1);
                            } else {
                              _finishCooking();
                            }
                          },
                    child: Text(
                      _index < _steps.length - 1
                          ? s.nextStep
                          : s.finishCooking,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
