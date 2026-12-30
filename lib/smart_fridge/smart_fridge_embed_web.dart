import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'smart_fridge_catalog.dart';

/// Browser-native Three.js host for the Pantry Smart Fridge.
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
  static int _nextViewId = 0;

  late final int _viewId = _nextViewId++;
  late final String _viewType = 'fridgechef-smart-fridge-$_viewId';
  web.HTMLDivElement? _host;
  bool _moduleRequested = false;
  bool _booted = false;
  int? _generation;

  @override
  void initState() {
    super.initState();
    _registerFactory();
    _bindFlutterCallback();
  }

  @override
  void didUpdateWidget(covariant SmartFridgeEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameItems(oldWidget.items, widget.items) ||
        !_sameIds(oldWidget.addedIds, widget.addedIds) ||
        !_sameIds(oldWidget.removedIds, widget.removedIds)) {
      _syncItems();
    }
    if (oldWidget.paused != widget.paused) {
      _setPaused(widget.paused);
    }
  }

  @override
  void dispose() {
    if (_generation != null) {
      _callFridge('dispose', _generation!.toJS);
    }
    super.dispose();
  }

  Future<void> reload() async {
    _booted = false;
    _callFridge('dispose', _generation?.toJS);
    await _boot();
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _sameItems(
    List<Map<String, dynamic>> a,
    List<Map<String, dynamic>> b,
  ) {
    if (a.length != b.length) return false;
    final other = {for (final item in b) item['id']: item};
    for (final item in a) {
      final match = other[item['id']];
      if (match == null) return false;
      if (item['name'] != match['name'] ||
          item['quantity'] != match['quantity'] ||
          item['category'] != match['category'] ||
          item['imageUrl'] != match['imageUrl'] ||
          item['expired'] != match['expired'] ||
          item['expiringSoon'] != match['expiringSoon'] ||
          item['daysUntilExpiry'] != match['daysUntilExpiry']) {
        return false;
      }
    }
    return true;
  }

  void _registerFactory() {
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final host = web.HTMLDivElement()
        ..id = 'fridgechef-smart-fridge-host-$_viewId'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.overflow = 'hidden'
        ..style.backgroundColor = '#F8F5EF'
        ..style.touchAction = 'none';
      _host = host;
      return host;
    });
  }

  void _bindFlutterCallback() {
    globalContext.setProperty(
      'FridgeChefSmartFridgeOnEvent'.toJS,
      ((JSAny? payload) {
        final data = payload?.dartify();
        if (data is Map<String, dynamic>) {
          widget.onEvent(data);
        } else if (data is Map) {
          widget.onEvent(Map<String, dynamic>.from(data));
        }
      }).toJS,
    );
  }

  Future<void> _boot() async {
    var host = _host;
    if (host == null) {
      for (var i = 0; i < 120 && host == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        host = _host;
      }
    }
    if (host == null) {
      widget.onEvent({
        'type': 'error',
        'message': 'The Smart Fridge host element was not created.',
      });
      return;
    }

    widget.onEvent({'type': 'loading'});
    host.innerHTML = '<div id="fridge-stage" style="width:100%;height:100%;"></div>'.toJS;
    globalContext.setProperty('FridgeChefSmartFridgeHost'.toJS, host);

    try {
      await _ensureModule();
      final boot = globalContext.getProperty('FridgeChefSmartFridgeBoot'.toJS);
      if (boot == null) {
        widget.onEvent({
          'type': 'error',
          'message': 'The Smart Fridge Three.js module did not start.',
          'fallback': true,
        });
        return;
      }
      final options = <String, Object?>{
        'assetBase': SmartFridgeCatalog.webAssetBase(),
        'modelUrl': 'models/${SmartFridgeCatalog.modelFile}',
        'items': widget.items,
      }.jsify();
      final generation = (boot as JSFunction).callAsFunction(null, options);
      final decoded = generation?.dartify();
      _generation = decoded is int
          ? decoded
          : decoded is num
              ? decoded.toInt()
              : null;
      _booted = true;
      _syncItems();
      _setPaused(widget.paused);
    } catch (error) {
      widget.onEvent({
        'type': 'error',
        'message': error.toString(),
        'fallback': true,
      });
    }
  }

  Future<void> _ensureModule() async {
    if (globalContext.getProperty('FridgeChefSmartFridgeBoot'.toJS) != null) {
      return;
    }
    if (_moduleRequested) {
      await _waitForBoot();
      return;
    }
    _moduleRequested = true;

    final script = web.HTMLScriptElement()
      ..type = 'module'
      ..src =
          '${SmartFridgeCatalog.webAssetUrl('fridge_scene.js')}?v=${DateTime.now().millisecondsSinceEpoch}'
      ..setAttribute('data-fridgechef-smart-fridge', 'true');
    web.document.head!.appendChild(script);
    await _waitForBoot();
  }

  Future<void> _waitForBoot() async {
    for (var i = 0; i < 160; i++) {
      if (globalContext.getProperty('FridgeChefSmartFridgeBoot'.toJS) != null) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    throw StateError('Timed out loading the local Smart Fridge module.');
  }

  void _syncItems() {
    if (!_booted) return;
    final options = <String, Object?>{
      'addedIds': widget.addedIds,
      'removedIds': widget.removedIds,
    }.jsify();
    _callFridge('setItems', widget.items.jsify(), options);
  }

  void _setPaused(bool paused) {
    if (!_booted) return;
    _callFridge('setPaused', paused.toJS);
  }

  void _callFridge(String method, [JSAny? arg, JSAny? arg2]) {
    final fridge = globalContext.getProperty('FridgeChefSmartFridge'.toJS);
    if (fridge == null) return;
    final object = fridge as JSObject;
    final fn = object.getProperty(method.toJS);
    if (fn == null) return;
    if (arg == null) {
      (fn as JSFunction).callAsFunction(object);
    } else if (arg2 == null) {
      (fn as JSFunction).callAsFunction(object, arg);
    } else {
      (fn as JSFunction).callAsFunction(object, arg, arg2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(
      viewType: _viewType,
      onPlatformViewCreated: (_) {
        _boot();
      },
    );
  }
}
