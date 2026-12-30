import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../api/meal_api.dart';
import '../layout/web_page_frame.dart';
import '../l10n/app_strings.dart';
import '../providers/favorites_provider.dart';
import '../providers/pantry_provider.dart';
import '../services/gemini_service.dart';
import '../services/match_service.dart';
import '../theme/app_motion.dart';
import '../widgets/app_overlays.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key, this.embedded = false});

  /// Compact layout for the desktop assistant panel. Uses the same Gemini
  /// conversation flow as the full-screen assistant.
  final bool embedded;

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<String> _extractRecipeNames(String text) {
    final names = <String>{};
    final bold = RegExp(r'\*\*([^*]{3,60})\*\*');
    for (final m in bold.allMatches(text)) {
      final v = m.group(1)?.trim();
      if (v != null && !v.contains(':') && v.split(' ').length <= 6) {
        names.add(v);
      }
    }
    final numbered = RegExp(
      r'(?:^|\n)\s*\d+[\.\)]\s+\*?\*?:?\s*([A-ZÀ-ÖØ-öø-ÿ][^\n]{2,50})',
      multiLine: true,
    );
    for (final m in numbered.allMatches(text)) {
      var v = m.group(1)?.trim() ?? '';
      v = v.replaceAll(RegExp(r'[\*_]'), '').split(RegExp(r'[:\-–]')).first.trim();
      if (v.length >= 3 && v.split(' ').length <= 6) names.add(v);
    }
    return names.take(4).toList();
  }

  Future<void> _openRecipeByName(String name) async {
    final s = AppStrings.read(context);
    showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(s.searchingRecipe)),
          ],
        ),
      ),
    );
    try {
      final results = await MealApi().searchByName(name);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.recipeNotFound)),
        );
        return;
      }
      final meal = results.first;
      final pantryItems = context.read<PantryProvider>().items;
      final match = MatchService.matchMeal(
        meal: meal,
        pantryNames: pantryItems.map((e) => e.name).toList(),
        pantryItems: pantryItems,
      );
      if (!mounted) return;
      context.push('/recipe/${meal.id}', extra: match);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errorMessage(e))),
      );
    }
  }

  Future<void> _favoriteByName(String name) async {
    final s = AppStrings.read(context);
    try {
      final results = await MealApi().searchByName(name);
      if (!mounted) return;
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.recipeNotFound)),
        );
        return;
      }
      final ok =
          await context.read<FavoritesProvider>().toggleFavorite(results.first);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? s.favoriteAdded : s.favoriteFailed)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errorMessage(e))),
      );
    }
  }

  Future<void> _cookModeByName(String name) async {
    final s = AppStrings.read(context);
    showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(s.searchingRecipe)),
          ],
        ),
      ),
    );
    try {
      final results = await MealApi().searchByName(name);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.recipeNotFound)),
        );
        return;
      }
      context.push('/cook-mode', extra: results.first);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errorMessage(e))),
      );
    }
  }

  Future<void> _cookFromPantry() async {
    final names =
        context.read<PantryProvider>().items.map((e) => e.name).toList();
    if (names.isEmpty) return;
    context.push('/cook-now', extra: names);
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    _controller.clear();
    final history = _messages
        .where((m) => !m.isError)
        .map((m) => GeminiTurn(text: m.text, isUser: m.isUser))
        .toList();

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final response = await GeminiService.instance.sendConversation(
        history: history,
        message: text,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text: response,
            isUser: false,
            recipeHints: _extractRecipeNames(response),
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      final s = AppStrings.read(context);
      setState(() {
        _messages.add(_ChatMessage(
          text: s.geminiError(e),
          isUser: false,
          isError: true,
        ));
      });
    } finally {
      if (mounted) setState(() => _isSending = false);
      _scrollToBottom();
    }
  }

  Future<void> _askRecipeSuggestion() async {
    final pantry = context.read<PantryProvider>();
    final ingredients = pantry.items.map((e) => e.name).toList();
    if (ingredients.isEmpty) return;

    final s = AppStrings.read(context);
    final prompt = s.isTr
        ? 'Mutfağımdaki malzemeler: ${ingredients.join(", ")}. Bunlarla ne pişirebilirim? Tarif isimlerini **kalın** yaz.'
        : 'My pantry ingredients: ${ingredients.join(", ")}. What can I cook? Put recipe names in **bold**.';

    _controller.text = prompt;
    await _send();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final pantry = context.watch<PantryProvider>();

    final conversation = Column(
      children: [
        if (widget.embedded)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (pantry.items.isNotEmpty)
                    IconButton(
                      tooltip: s.cookNowFromChat,
                      onPressed: _cookFromPantry,
                      icon: const Icon(Icons.restaurant_rounded, size: 20),
                    ),
                  IconButton(
                    tooltip: s.clearChat,
                    onPressed: _messages.isEmpty
                        ? null
                        : () {
                            setState(() => _messages.clear());
                          },
                    icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: _messages.isEmpty
              ? _EmptyChat(
                  compact: widget.embedded,
                  onSuggest: pantry.items.isEmpty ? null : _askRecipeSuggestion,
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    widget.embedded ? 12 : 16,
                    16,
                    widget.embedded ? 12 : 16,
                    8,
                  ),
                  itemCount: _messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return const _TypingIndicator();
                    }
                    return _MessageBubble(
                      message: _messages[index],
                      onOpenRecipe: _openRecipeByName,
                      onFavorite: _favoriteByName,
                      onCookNow: _cookFromPantry,
                      onCookMode: _cookModeByName,
                    );
                  },
                ),
        ),
        if (pantry.items.isNotEmpty && _messages.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.restaurant, size: 18),
                  label: Text(s.suggestFromPantry),
                  onPressed: _isSending ? null : _askRecipeSuggestion,
                ),
              ],
            ),
          ),
        _ChatInput(
          controller: _controller,
          isSending: _isSending,
          onSend: _send,
          hint: s.typeMessage,
          heroTag: widget.embedded ? 'chatSendPanel' : 'chatSend',
        ),
      ],
    );

    if (widget.embedded) {
      return Material(
        color: colorScheme.surfaceContainerLowest,
        child: conversation,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.smart_toy_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(s.chatbot),
          ],
        ),
        actions: [
          if (pantry.items.isNotEmpty)
            IconButton(
              tooltip: s.cookNowFromChat,
              onPressed: _cookFromPantry,
              icon: const Icon(Icons.restaurant_rounded),
            ),
          IconButton(
            tooltip: s.clearChat,
            onPressed: _messages.isEmpty
                ? null
                : () {
                    setState(() => _messages.clear());
                  },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: WebPageFrame(
        maxWidth: 920,
        child: conversation,
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
    this.recipeHints = const [],
  });
  final String text;
  final bool isUser;
  final bool isError;
  final List<String> recipeHints;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onOpenRecipe,
    required this.onFavorite,
    required this.onCookNow,
    required this.onCookMode,
  });
  final _ChatMessage message;
  final ValueChanged<String> onOpenRecipe;
  final ValueChanged<String> onFavorite;
  final VoidCallback onCookNow;
  final ValueChanged<String> onCookMode;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: message.isError
              ? colorScheme.errorContainer
              : isUser
                  ? colorScheme.primary
                  : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: message.isError
                        ? colorScheme.onErrorContainer
                        : isUser
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                    height: 1.4,
                  ),
            ),
            if (!isUser && !message.isError) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.restaurant_menu, size: 16),
                    label: Text(s.cookNowFromChat),
                    onPressed: onCookNow,
                  ),
                  ...message.recipeHints.map(
                    (name) => ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(name, maxLines: 1),
                      onPressed: () => onOpenRecipe(name),
                      avatar: const Icon(Icons.open_in_new, size: 16),
                    ),
                  ),
                  ...message.recipeHints.take(1).map(
                        (name) => ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(s.cookMode),
                          onPressed: () => onCookMode(name),
                          avatar: const Icon(Icons.timer_outlined, size: 16),
                        ),
                      ),
                  ...message.recipeHints.take(1).map(
                        (name) => ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(s.saveFavoriteFromChat),
                          onPressed: () => onFavorite(name),
                          avatar: const Icon(Icons.favorite_border, size: 16),
                        ),
                      ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduce(context)) {
      _pulse.stop();
      _pulse.value = 1;
      return;
    }
    if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SizedBox(
          width: 48,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(3, (i) {
                  final t = (_pulse.value + i * 0.18) % 1.0;
                  final opacity = 0.35 + 0.65 * (1 - (t - 0.5).abs() * 2);
                  return Opacity(
                    opacity: opacity.clamp(0.35, 1),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ChatInput extends StatelessWidget {
  const _ChatInput({
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.hint,
    this.heroTag = 'chatSend',
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final String hint;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: hint,
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: 8),
            FloatingActionButton.small(
              heroTag: heroTag,
              onPressed: isSending ? null : onSend,
              child: isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({this.onSuggest, this.compact = false});
  final VoidCallback? onSuggest;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 20 : 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(compact ? 14 : 20),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.smart_toy_rounded,
                size: compact ? 32 : 48,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.chatbotWelcome,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              s.chatbotHint,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _SuggestionChip(
                  icon: Icons.lightbulb_outline,
                  label: s.chipCookingTip,
                ),
                _SuggestionChip(
                  icon: Icons.swap_horiz,
                  label: s.chipSubstitute,
                ),
                if (onSuggest != null)
                  ActionChip(
                    avatar: Icon(
                      Icons.restaurant,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    label: Text(s.suggestFromPantry),
                    onPressed: onSuggest,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Chip(
      avatar: Icon(icon, size: 18, color: colorScheme.primary),
      label: Text(label),
    );
  }
}
