import 'dart:io';

import 'package:flutter/services.dart';

import 'recipe_3d_catalog.dart';

/// Serves bundled Three.js files and GLB models from 127.0.0.1.
///
/// WKWebView blocks ES module imports from `file://` URLs. A loopback
/// HTTP origin keeps the viewer local without a CDN.
class Recipe3DAssetServer {
  HttpServer? _server;
  Directory? _root;

  bool get isRunning => _server != null;

  Future<Uri> start({required String modelPath}) async {
    await dispose();
    _root = await _extractAssets();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handleRequest, onError: (_) {});
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: server.port,
      path: '/index.html',
      queryParameters: {'model': modelPath},
    );
  }

  Future<void> dispose() async {
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
    }
  }

  Future<Directory> _extractAssets() async {
    final root = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}fridgechef_recipe_3d',
    );
    if (!await root.exists()) {
      await root.create(recursive: true);
    }

    for (final assetPath in Recipe3DCatalog.bundledAssetPaths) {
      final relative = assetPath.replaceFirst('assets/recipe_3d/', '');
      final file = File(
        '${root.path}${Platform.pathSeparator}${relative.replaceAll('/', Platform.pathSeparator)}',
      );
      await file.parent.create(recursive: true);
      final data = await rootBundle.load(assetPath);
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return root;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final root = _root;
    if (root == null) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
      return;
    }

    try {
      final relative = request.uri.path == '/'
          ? 'index.html'
          : request.uri.path.replaceFirst(RegExp(r'^/'), '');
      if (relative.contains('..')) {
        request.response.statusCode = HttpStatus.forbidden;
        await request.response.close();
        return;
      }

      final file = File(
        '${root.path}${Platform.pathSeparator}${relative.replaceAll('/', Platform.pathSeparator)}',
      );
      if (!await file.exists()) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }

      request.response.headers
        ..set(HttpHeaders.cacheControlHeader, 'no-cache')
        ..set('Access-Control-Allow-Origin', '*')
        ..contentType = _contentTypeFor(file.path);
      await request.response.addStream(file.openRead());
      await request.response.close();
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }

  ContentType _contentTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.html')) {
      return ContentType('text', 'html', charset: 'utf-8');
    }
    if (lower.endsWith('.js')) {
      return ContentType('text', 'javascript', charset: 'utf-8');
    }
    if (lower.endsWith('.glb')) {
      return ContentType('model', 'gltf-binary');
    }
    if (lower.endsWith('.json')) {
      return ContentType('application', 'json', charset: 'utf-8');
    }
    return ContentType.binary;
  }
}
