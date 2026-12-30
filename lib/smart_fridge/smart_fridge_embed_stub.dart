import 'package:flutter/widgets.dart';

/// Non-web stub. Pantry uses the 2D fallback off Flutter Web.
class SmartFridgeEmbed extends StatefulWidget {
  const SmartFridgeEmbed({
    super.key,
    required this.items,
    required this.paused,
    required this.onEvent,
    this.addedIds = const [],
    this.removedIds = const [],
  });

  final List<Map<String, dynamic>> items;
  final List<String> addedIds;
  final List<String> removedIds;
  final bool paused;
  final ValueChanged<Map<String, dynamic>> onEvent;

  @override
  State<SmartFridgeEmbed> createState() => SmartFridgeEmbedState();
}

class SmartFridgeEmbedState extends State<SmartFridgeEmbed> {
  Future<void> reload() async {}

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
