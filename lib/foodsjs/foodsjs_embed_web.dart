import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'foodsjs_catalog.dart';

/// Browser-native FoodsJS host for Flutter Web.
///
/// Loads the isolated `assets/foodsjs/viewer.js` module and the vendored
/// Three.js r185 build. The existing r170 recipe and fridge viewers stay
/// on their own import-map entry.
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
  static int _nextViewId = 0;

  late final int _viewId = _nextViewId++;
  late final String _viewType = 'fridgechef-foodsjs-$_viewId';
  web.HTMLDivElement? _host;
  bool _moduleRequested = false;
  bool _booted = false;

  @override
  void initState() {
    super.initState();
    _registerFactory();
    _bindFlutterCallback();
  }

  @override
  void didUpdateWidget(covariant FoodsJsEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _loadDish();
    }
    if (oldWidget.paused != widget.paused) {
      _setPaused(widget.paused);
    }
  }

  @override
  void dispose() {
    _callViewer('dispose');
    super.dispose();
  }

  Future<void> reload() async {
    _booted = false;
    _callViewer('dispose');
    await _boot();
  }

  void _registerFactory() {
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final host = web.HTMLDivElement()
        ..id = 'fridgechef-foodsjs-host-$_viewId'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.overflow = 'hidden'
        ..style.backgroundColor = '#EFE8DC'
        ..style.touchAction = 'none';
      _prepareHost(host);
      _host = host;
      globalContext.setProperty('FridgeChefFoodsHost'.toJS, host);
      return host;
    });
  }

  void _bindFlutterCallback() {
    globalContext.setProperty(
      'FridgeChefFoodsViewerOnEvent'.toJS,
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
      for (var i = 0; i < 40 && host == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        host = _host;
      }
    }
    if (host == null) {
      widget.onEvent({
        'type': 'error',
        'message': 'The FoodsJS viewer host element was not created.',
      });
      return;
    }

    widget.onEvent({'type': 'loading'});
    _prepareHost(host);
    globalContext.setProperty('FridgeChefFoodsHost'.toJS, host);
    globalContext.setProperty('FRIDGECHEF_FOODS_MANUAL'.toJS, true.toJS);

    try {
      await _ensureModule();
      final boot = globalContext.getProperty('FridgeChefFoodsViewerBoot'.toJS);
      if (boot == null) {
        widget.onEvent({
          'type': 'error',
          'message': 'The FoodsJS viewer module did not start.',
        });
        return;
      }
      final options = <String, String>{
        'kind': widget.kind,
      }.jsify();
      (boot as JSFunction).callAsFunction(null, options);
      _booted = true;
      _setPaused(widget.paused);
    } catch (error) {
      widget.onEvent({
        'type': 'error',
        'message': error.toString(),
      });
    }
  }

  void _prepareHost(web.HTMLDivElement host) {
    host.innerHTML = '''
      <div id="foods-stage" style="position:relative;width:100%;height:100%;background:radial-gradient(circle at 50% 28%, #f7f1e6 0%, #efe8dc 58%, #e4d9c8 100%);"></div>
    '''
        .toJS;
  }

  Future<void> _ensureModule() async {
    if (globalContext.getProperty('FridgeChefFoodsViewerBoot'.toJS) != null) {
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
          '${FoodsJsCatalog.webAssetUrl('viewer.js')}?v=${DateTime.now().millisecondsSinceEpoch}'
      ..setAttribute('data-fridgechef-foodsjs', 'true');
    web.document.head!.appendChild(script);
    await _waitForBoot();
  }

  Future<void> _waitForBoot() async {
    for (var i = 0; i < 160; i++) {
      if (globalContext.getProperty('FridgeChefFoodsViewerBoot'.toJS) != null) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    throw StateError(
      'Timed out loading the local FoodsJS viewer module. Check that FoodsJS assets and the Three.js r185 import-map scope are available.',
    );
  }

  void _loadDish() {
    if (!_booted) return;
    _callViewer('loadDish', widget.kind.toJS);
  }

  void _setPaused(bool paused) {
    if (!_booted) return;
    _callViewer('setPaused', paused.toJS);
  }

  void _callViewer(String method, [JSAny? arg]) {
    final viewer = globalContext.getProperty('FridgeChefFoodsViewer'.toJS);
    if (viewer == null) return;
    final object = viewer as JSObject;
    final fn = object.getProperty(method.toJS);
    if (fn == null) return;
    if (arg == null) {
      (fn as JSFunction).callAsFunction(object);
    } else {
      (fn as JSFunction).callAsFunction(object, arg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(
      viewType: _viewType,
      onPlatformViewCreated: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _boot();
        });
      },
    );
  }
}
