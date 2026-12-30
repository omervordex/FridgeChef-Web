import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/ingredient.dart';
import '../smart_fridge/smart_fridge_embed.dart';
import '../smart_fridge/smart_fridge_payload.dart';
import '../theme/app_theme.dart';
import 'smart_fridge_fallback.dart';

/// Interactive Smart Fridge for Pantry.
///
/// Flutter Web hosts a browser-native Three.js scene. Other platforms and
/// WebGL failures use [SmartFridgeFallback]. Recipe Detail is unrelated.
/// The scene is display-only; [PantryProvider] remains the data source.
class SmartFridgeViewer extends StatefulWidget {
  const SmartFridgeViewer({
    super.key,
    required this.items,
    this.isLoading = false,
    this.height = 340,
    this.paused = false,
    this.usePlatformView = true,
  });

  final List<Ingredient> items;
  final bool isLoading;
  final double height;
  final bool paused;
  final bool usePlatformView;

  @override
  State<SmartFridgeViewer> createState() => SmartFridgeViewerState();
}

class SmartFridgeViewerState extends State<SmartFridgeViewer> {
  final GlobalKey<SmartFridgeEmbedState> _embedKey =
      GlobalKey<SmartFridgeEmbedState>();
  Map<String, String> _known = {};
  List<String> _addedIds = const [];
  List<String> _removedIds = const [];
  bool _hydrated = false;
  bool _failed = false;
  bool _sceneReady = false;
  String? _error;

  bool get _useWebEmbed => kIsWeb && widget.usePlatformView && !_failed;

  @override
  void initState() {
    super.initState();
    _capture(widget.items, animate: false);
    if (!widget.isLoading) _hydrated = true;
  }

  @override
  void didUpdateWidget(covariant SmartFridgeViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final animate = _hydrated && !widget.isLoading;
    _capture(widget.items, animate: animate);
    if (!widget.isLoading) _hydrated = true;
  }

  void _capture(List<Ingredient> items, {required bool animate}) {
    final next = {
      for (final item in items) item.id: SmartFridgePayload.fingerprint(item),
    };
    if (!animate) {
      _addedIds = const [];
      _removedIds = const [];
    } else {
      _addedIds = next.keys.where((id) => !_known.containsKey(id)).toList();
      _removedIds = _known.keys.where((id) => !next.containsKey(id)).toList();
    }
    _known = next;
  }

  List<Map<String, dynamic>> get _payload =>
      SmartFridgePayload.fromItems(widget.items);

  void _onEvent(Map<String, dynamic> event) {
    final type = event['type'] as String?;
    if (type != 'ready' && type != 'error') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (type == 'ready') {
        setState(() => _sceneReady = true);
      } else {
        setState(() {
          _failed = true;
          _sceneReady = false;
          _error = event['message'] as String?;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final showLoading = (widget.isLoading && widget.items.isEmpty) ||
        (_useWebEmbed && !_sceneReady && !_failed);

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_useWebEmbed)
                SmartFridgeEmbed(
                  key: _embedKey,
                  items: _payload,
                  addedIds: _addedIds,
                  removedIds: _removedIds,
                  paused: widget.paused,
                  onEvent: _onEvent,
                )
              else
                SmartFridgeFallback(
                  items: widget.items,
                  isLoading: widget.isLoading,
                ),
              if (showLoading)
                const ColoredBox(
                  color: Color(0x66F8F5EF),
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.ivory.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        _failed
                            ? (_error ?? s.smartFridgeFallback)
                            : showLoading
                                ? s.smartFridgeLoading
                                : s.smartFridgeHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.espressoMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
