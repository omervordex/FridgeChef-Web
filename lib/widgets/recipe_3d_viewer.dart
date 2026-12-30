import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../recipe_3d/recipe_3d_asset_server.dart';
import '../recipe_3d/recipe_3d_catalog.dart';
import '../recipe_3d/recipe_3d_embed.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'app_empty_state.dart';

/// Isolated Three.js food viewer.
///
/// Pass a catalog [modelId] or a recipe identity. On mobile the widget owns
/// the WebView, local asset server, and pause/dispose lifecycle. On Flutter
/// Web it hosts a browser-native Three.js canvas through [Recipe3DEmbed].
/// It does not replace Recipe Detail; that screen can opt in later through
/// [RecipeHeroMedia.viewer].
class Recipe3DViewer extends StatefulWidget {
  const Recipe3DViewer({
    super.key,
    this.modelId,
    this.recipeId,
    this.category,
    this.height,
    this.paused = false,
    this.usePlatformView = true,
    this.onStatusChanged,
  });

  final String? modelId;
  final String? recipeId;
  final String? category;
  final double? height;
  final bool paused;

  /// Set to false in widget tests so the platform view is not created.
  final bool usePlatformView;
  final ValueChanged<Recipe3DViewerStatus>? onStatusChanged;

  String get resolvedModelId => Recipe3DCatalog.modelIdForRecipe(
        recipeId: recipeId,
        category: category,
        explicitModelId: modelId,
      );

  @override
  State<Recipe3DViewer> createState() => Recipe3DViewerState();
}

enum Recipe3DViewerStatus { loading, ready, error, paused }

class Recipe3DViewerState extends State<Recipe3DViewer>
    with WidgetsBindingObserver {
  final Recipe3DAssetServer _server = Recipe3DAssetServer();
  final GlobalKey<Recipe3DEmbedState> _webEmbedKey =
      GlobalKey<Recipe3DEmbedState>();
  WebViewController? _controller;
  Recipe3DViewerStatus _status = Recipe3DViewerStatus.loading;
  String? _error;
  bool _pageReady = false;
  bool _visible = true;

  bool get _useWebEmbed => kIsWeb && widget.usePlatformView;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_useWebEmbed) {
      _status = Recipe3DViewerStatus.loading;
    } else if (widget.usePlatformView && !kIsWeb) {
      _bootstrap();
    } else if (!widget.usePlatformView) {
      _status = Recipe3DViewerStatus.ready;
    } else {
      _status = Recipe3DViewerStatus.error;
      _error = 'The 3D viewer is not available on this platform.';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncVisibility();
  }

  @override
  void didUpdateWidget(covariant Recipe3DViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resolvedModelId != widget.resolvedModelId) {
      _loadResolvedModel();
    }
    if (oldWidget.paused != widget.paused) {
      _applyPaused();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _syncVisibility();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tearDown();
    super.dispose();
  }

  Future<void> reload() async {
    if (_useWebEmbed) {
      _error = null;
      _setStatus(Recipe3DViewerStatus.loading);
      await WidgetsBinding.instance.endOfFrame;
      await _webEmbedKey.currentState?.reload();
      return;
    }
    await _bootstrap();
  }

  Future<void> _bootstrap() async {
    _setStatus(Recipe3DViewerStatus.loading);
    _error = null;
    _pageReady = false;

    try {
      final uri = await _server.start(
        modelPath: Recipe3DCatalog.viewerModelPath(widget.resolvedModelId),
      );
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      // WKWebView on macOS does not implement opaque/background color.
      if (defaultTargetPlatform != TargetPlatform.macOS) {
        await controller.setBackgroundColor(AppColors.cream);
      }
      await controller.enableZoom(false);
      await controller.addJavaScriptChannel(
        'FlutterChannel',
        onMessageReceived: _onJavaScriptMessage,
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _pageReady = true;
            _applyPaused();
            _loadResolvedModel();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? true) {
              _fail(error.description);
            }
          },
        ),
      );
      await controller.loadRequest(uri);
      if (!mounted) {
        await _server.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (error) {
      _fail(error.toString());
    }
  }

  void _onJavaScriptMessage(JavaScriptMessage message) {
    try {
      final data = jsonDecode(message.message);
      if (data is! Map<String, dynamic>) return;
      _handleViewerEvent(data);
    } catch (_) {
      // Ignore malformed bridge messages.
    }
  }

  void _onWebViewerEvent(Map<String, dynamic> data) {
    _handleViewerEvent(data);
  }

  void _handleViewerEvent(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'ready':
        _pageReady = true;
        _applyPaused();
        break;
      case 'loading':
        _setStatus(Recipe3DViewerStatus.loading);
        break;
      case 'loaded':
        _setStatus(
          _shouldPause
              ? Recipe3DViewerStatus.paused
              : Recipe3DViewerStatus.ready,
        );
        break;
      case 'paused':
        _setStatus(Recipe3DViewerStatus.paused);
        break;
      case 'resumed':
        _setStatus(Recipe3DViewerStatus.ready);
        break;
      case 'error':
        _fail(data['message']?.toString() ?? '3D viewer error');
        break;
    }
  }

  Future<void> _loadResolvedModel() async {
    if (_useWebEmbed) return;
    final controller = _controller;
    if (controller == null || !_pageReady) return;
    final path = Recipe3DCatalog.viewerModelPath(widget.resolvedModelId);
    await controller.runJavaScript(
      "window.FridgeChefViewer && window.FridgeChefViewer.loadModel('$path');",
    );
  }

  bool get _shouldPause {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final appPaused = lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.inactive ||
        lifecycle == AppLifecycleState.hidden;
    return widget.paused || !_visible || appPaused;
  }

  void _syncVisibility() {
    final routeVisible = ModalRoute.of(context)?.isCurrent ?? true;
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    _visible = routeVisible && tickerEnabled;
    _applyPaused();
  }

  Future<void> _applyPaused() async {
    if (_status == Recipe3DViewerStatus.error) return;
    if (_useWebEmbed) {
      if (_status == Recipe3DViewerStatus.loading) return;
      if (!mounted) return;
      setState(() {
        _status = _shouldPause
            ? Recipe3DViewerStatus.paused
            : Recipe3DViewerStatus.ready;
      });
      widget.onStatusChanged?.call(_status);
      return;
    }
    final controller = _controller;
    if (controller == null || !_pageReady) return;
    final paused = _shouldPause;
    await controller.runJavaScript(
      'window.FridgeChefViewer && window.FridgeChefViewer.setPaused($paused);',
    );
    if (!mounted) return;
    if (_status == Recipe3DViewerStatus.error) return;
    _setStatus(
      paused ? Recipe3DViewerStatus.paused : Recipe3DViewerStatus.ready,
    );
  }

  Future<void> _tearDown() async {
    if (_useWebEmbed) return;
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      try {
        await controller.runJavaScript(
          'window.FridgeChefViewer && window.FridgeChefViewer.dispose();',
        );
        await controller.loadRequest(Uri.parse('about:blank'));
      } catch (_) {}
    }
    await _server.dispose();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _status = Recipe3DViewerStatus.error;
      _error = message;
    });
    widget.onStatusChanged?.call(Recipe3DViewerStatus.error);
  }

  void _setStatus(Recipe3DViewerStatus status) {
    if (!mounted || _status == status) return;
    setState(() => _status = status);
    widget.onStatusChanged?.call(status);
  }

  @override
  Widget build(BuildContext context) {
    final child = _buildBody();
    if (widget.height == null) return child;
    return SizedBox(height: widget.height, width: double.infinity, child: child);
  }

  Widget _buildBody() {
    if (!widget.usePlatformView) {
      return const ColoredBox(
        color: AppColors.cream,
        child: Center(
          child: Text('3D viewer placeholder'),
        ),
      );
    }

    if (_status == Recipe3DViewerStatus.error) {
      final s = AppStrings.of(context);
      return ColoredBox(
        color: AppColors.cream,
        child: AppEmptyState(
          icon: Icons.view_in_ar_outlined,
          title: s.foodsJsDishUnavailable,
          message: s.userFacingError(_error ?? '3D view unavailable'),
          actionLabel: s.retry,
          onAction: reload,
        ),
      );
    }

    if (_useWebEmbed) {
      return ColoredBox(
        color: AppColors.cream,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Recipe3DEmbed(
              key: _webEmbedKey,
              modelId: widget.resolvedModelId,
              paused: _shouldPause,
              onEvent: _onWebViewerEvent,
            ),
            if (_status == Recipe3DViewerStatus.loading)
              const ColoredBox(
                color: Color(0xCCEFE8DC),
                child: Center(child: AppLoading()),
              ),
          ],
        ),
      );
    }

    return ColoredBox(
      color: AppColors.cream,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_controller != null) WebViewWidget(controller: _controller!),
          if (_status == Recipe3DViewerStatus.loading)
            const ColoredBox(
              color: Color(0xCCEFE8DC),
              child: Center(child: AppLoading()),
            ),
        ],
      ),
    );
  }
}
