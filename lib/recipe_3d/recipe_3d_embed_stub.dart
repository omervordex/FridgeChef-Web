import 'package:flutter/widgets.dart';

/// Mobile and test stub. The browser-native viewer is web-only.
class Recipe3DEmbed extends StatefulWidget {
  const Recipe3DEmbed({
    super.key,
    required this.modelId,
    required this.paused,
    required this.onEvent,
  });

  final String modelId;
  final bool paused;
  final ValueChanged<Map<String, dynamic>> onEvent;

  @override
  State<Recipe3DEmbed> createState() => Recipe3DEmbedState();
}

class Recipe3DEmbedState extends State<Recipe3DEmbed> {
  Future<void> reload() async {}

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
