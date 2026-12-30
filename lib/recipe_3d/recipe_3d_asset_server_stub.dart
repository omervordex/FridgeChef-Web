/// Web fallback. The isolated 3D prototype is served from a loopback
/// HTTP server on IO platforms so WKWebView can load ES modules and GLB files.
class Recipe3DAssetServer {
  bool get isRunning => false;

  Future<Uri> start({required String modelPath}) async {
    throw UnsupportedError(
      'The local 3D asset server is available on IO platforms.',
    );
  }

  Future<void> dispose() async {}
}
