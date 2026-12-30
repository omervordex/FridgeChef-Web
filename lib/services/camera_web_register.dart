import 'package:camera_web/camera_web.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// Ensures the federated web camera implementation is active.
/// Needed when auto-registration fails and CameraPlatform falls back
/// to the method-channel stub (MissingPluginException).
void registerCameraWebPlugin() {
  CameraPlugin.registerWith(webPluginRegistrar);
}
