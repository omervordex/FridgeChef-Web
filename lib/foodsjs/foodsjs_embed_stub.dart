import 'package:flutter/widgets.dart';

/// Non-web stub. The FoodsJS prototype is Chrome / Flutter Web only.
class FoodsJsEmbed extends StatefulWidget {
  const FoodsJsEmbed({
    super.key,
    required this.kind,
    required this.paused,
    required this.onEvent,
  });

  final String kind;
  final bool paused;
  final ValueChanged<Map<String, dynamic>> onEvent;

  @override
  State<FoodsJsEmbed> createState() => FoodsJsEmbedState();
}

class FoodsJsEmbedState extends State<FoodsJsEmbed> {
  Future<void> reload() async {}

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
