import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../foodsjs/foodsjs_catalog.dart';
import '../foodsjs/foodsjs_embed.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'app_empty_state.dart';

/// FoodsJS dish viewer for Chrome / Flutter Web.
///
/// Recipe photography stays on Recipe Detail. The existing Three.js recipe
/// viewer and Smart Fridge keep their own r170 runtime.
class FoodsJsViewer extends StatefulWidget {
  const FoodsJsViewer({
    super.key,
    this.kind = FoodsJsCatalog.defaultDish,
    this.height,
    this.paused = false,
    this.usePlatformView = true,
    this.onStatusChanged,
  });

  final String kind;
  final double? height;
  final bool paused;
  final bool usePlatformView;
  final ValueChanged<FoodsJsViewerStatus>? onStatusChanged;

  @override
  State<FoodsJsViewer> createState() => FoodsJsViewerState();
}

enum FoodsJsViewerStatus { loading, ready, error, paused }

class FoodsJsViewerState extends State<FoodsJsViewer>
    with WidgetsBindingObserver {
  final GlobalKey<FoodsJsEmbedState> _embedKey = GlobalKey<FoodsJsEmbedState>();
  final List<Map<String, dynamic>> _pendingEvents = [];
  FoodsJsViewerStatus _status = FoodsJsViewerStatus.loading;
  String? _error;
  bool _webUnavailable = false;
  bool _visible = true;
  bool _flushScheduled = false;

  bool get _useWebEmbed => kIsWeb && widget.usePlatformView;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_useWebEmbed) {
      _status = FoodsJsViewerStatus.loading;
    } else if (!widget.usePlatformView) {
      _status = FoodsJsViewerStatus.ready;
    } else {
      _status = FoodsJsViewerStatus.error;
      _webUnavailable = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncVisibility(schedule: true);
  }

  @override
  void didUpdateWidget(covariant FoodsJsViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _error = null;
      _webUnavailable = false;
      _status = FoodsJsViewerStatus.loading;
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
    super.dispose();
  }

  Future<void> reload() async {
    if (!_useWebEmbed) return;
    _error = null;
    _webUnavailable = false;
    _setStatus(FoodsJsViewerStatus.loading);
    await WidgetsBinding.instance.endOfFrame;
    await _embedKey.currentState?.reload();
  }

  void _onWebViewerEvent(Map<String, dynamic> data) {
    _pendingEvents.add(Map<String, dynamic>.from(data));
    if (_flushScheduled) return;
    _flushScheduled = true;
    // JS interop callbacks do not always request a Flutter frame, so a
    // post-frame flush would otherwise sit until the next unrelated rebuild.
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushScheduled = false;
      if (!mounted) {
        _pendingEvents.clear();
        return;
      }
      final events = List<Map<String, dynamic>>.from(_pendingEvents);
      _pendingEvents.clear();
      for (final event in events) {
        _handleViewerEvent(event);
      }
    });
  }

  void _handleViewerEvent(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'ready':
        _applyPaused();
        break;
      case 'loading':
        _setStatus(FoodsJsViewerStatus.loading);
        break;
      case 'loaded':
        _setStatus(
          _shouldPause
              ? FoodsJsViewerStatus.paused
              : FoodsJsViewerStatus.ready,
        );
        break;
      case 'paused':
        _setStatus(FoodsJsViewerStatus.paused);
        break;
      case 'resumed':
        if (_status != FoodsJsViewerStatus.loading) {
          _setStatus(FoodsJsViewerStatus.ready);
        }
        break;
      case 'error':
        _fail(data['message']?.toString() ?? '');
        break;
    }
  }

  bool get _shouldPause {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final appPaused = lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.inactive ||
        lifecycle == AppLifecycleState.hidden;
    return widget.paused || !_visible || appPaused;
  }

  void _syncVisibility({bool schedule = false}) {
    final routeVisible = ModalRoute.of(context)?.isCurrent ?? true;
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    _visible = routeVisible && tickerEnabled;
    if (schedule) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyPaused();
      });
      return;
    }
    _applyPaused();
  }

  void _applyPaused() {
    if (_status == FoodsJsViewerStatus.error) return;
    if (!_useWebEmbed) return;
    if (_status == FoodsJsViewerStatus.loading) return;
    if (!mounted) return;
    final next = _shouldPause
        ? FoodsJsViewerStatus.paused
        : FoodsJsViewerStatus.ready;
    if (_status == next) return;
    setState(() => _status = next);
    widget.onStatusChanged?.call(_status);
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _status = FoodsJsViewerStatus.error;
      _error = message;
    });
    widget.onStatusChanged?.call(FoodsJsViewerStatus.error);
  }

  void _setStatus(FoodsJsViewerStatus status) {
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
    final s = AppStrings.of(context);

    if (!widget.usePlatformView) {
      return const ColoredBox(
        color: AppColors.cream,
        child: Center(
          child: Text('FoodsJS viewer placeholder'),
        ),
      );
    }

    if (_status == FoodsJsViewerStatus.error) {
      return ColoredBox(
        color: AppColors.cream,
        child: AppEmptyState(
          icon: Icons.view_in_ar_outlined,
          title: s.foodsJsDishUnavailable,
          message: _webUnavailable
              ? s.foodsJsWebOnly
              : s.localizeFoodsJsError(_error),
          actionLabel: s.splashRetry,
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
            FoodsJsEmbed(
              key: _embedKey,
              kind: widget.kind,
              paused: _shouldPause,
              onEvent: _onWebViewerEvent,
            ),
            if (_status == FoodsJsViewerStatus.loading)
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
      child: AppEmptyState(
        icon: Icons.view_in_ar_outlined,
        title: s.foodsJsDishUnavailable,
        message: _webUnavailable
            ? s.foodsJsWebOnly
            : s.localizeFoodsJsError(_error),
      ),
    );
  }
}
