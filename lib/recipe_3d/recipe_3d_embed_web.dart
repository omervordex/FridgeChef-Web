import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'recipe_3d_catalog.dart';

/// Browser-native Three.js host for Flutter Web.
///
/// Reuses `assets/recipe_3d/viewer.js`, the bundled Three.js modules, and the
/// local GLB files. Mobile continues to use the isolated WebView path.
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
  static int _nextViewId = 0;

  late final int _viewId = _nextViewId++;
  late final String _viewType = 'fridgechef-recipe-3d-$_viewId';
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
  void didUpdateWidget(covariant Recipe3DEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.modelId != widget.modelId) {
      _loadModel();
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
        ..id = 'fridgechef-3d-host-$_viewId'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.overflow = 'hidden'
        ..style.backgroundColor = '#EFE8DC'
        ..style.touchAction = 'none';
      _host = host;
      return host;
    });
  }

  void _bindFlutterCallback() {
    globalContext.setProperty(
      'FridgeChefViewerOnEvent'.toJS,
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
      for (var i = 0; i < 20 && host == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        host = _host;
      }
    }
    if (host == null) {
      widget.onEvent({
        'type': 'error',
        'message': 'The 3D viewer host element was not created.',
      });
      return;
    }

    widget.onEvent({'type': 'loading'});
    _prepareHost(host);
    globalContext.setProperty(
      'FRIDGECHEF_ASSET_BASE'.toJS,
      Recipe3DCatalog.webAssetBase().toJS,
    );
    globalContext.setProperty('FRIDGECHEF_VIEWER_MANUAL'.toJS, true.toJS);

    try {
      await _ensureModule();
      final boot = globalContext.getProperty('FridgeChefViewerBoot'.toJS);
      if (boot == null) {
        widget.onEvent({
          'type': 'error',
          'message': 'The Three.js viewer module did not start.',
        });
        return;
      }
      final options = <String, String>{
        'assetBase': Recipe3DCatalog.webAssetBase(),
        'model': Recipe3DCatalog.viewerModelPath(widget.modelId),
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
      <div id="stage" style="position:relative;width:100%;height:100%;background:radial-gradient(circle at 50% 28%, #f7f1e6 0%, #efe8dc 58%, #e4d9c8 100%);">
        <div id="loading" style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;background:rgba(239,232,220,0.88);color:#302820;pointer-events:none;">
          Preparing the dish
        </div>
        <div id="error" class="hidden" style="display:none;"></div>
        <div id="error-detail"></div>
      </div>
    '''
        .toJS;
  }

  Future<void> _ensureModule() async {
    if (globalContext.getProperty('FridgeChefViewerBoot'.toJS) != null) {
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
          '${Recipe3DCatalog.webAssetUrl('viewer.js')}?v=${DateTime.now().millisecondsSinceEpoch}'
      ..setAttribute('data-fridgechef-viewer', 'true');
    web.document.head!.appendChild(script);
    await _waitForBoot();
  }

  Future<void> _waitForBoot() async {
    for (var i = 0; i < 80; i++) {
      if (globalContext.getProperty('FridgeChefViewerBoot'.toJS) != null) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    throw StateError('Timed out loading the local Three.js viewer module.');
  }

  void _loadModel() {
    if (!_booted) return;
    _callViewer(
      'loadModel',
      Recipe3DCatalog.viewerModelPath(widget.modelId).toJS,
    );
  }

  void _setPaused(bool paused) {
    if (!_booted) return;
    _callViewer('setPaused', paused.toJS);
  }

  void _callViewer(String method, [JSAny? arg]) {
    final viewer = globalContext.getProperty('FridgeChefViewer'.toJS);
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
        _boot();
      },
    );
  }
}
