import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Initializes Firebase App Check for local debug builds.
///
/// Release web builds used for the university Netlify demo do not activate
/// App Check and do not require a reCAPTCHA site key. Firebase AI Logic still
/// calls Gemini through `FirebaseAI.googleAI()`.
class AppCheckService {
  AppCheckService._();
  static final instance = AppCheckService._();

  bool _activated = false;
  Object? _activationError;

  bool get isActivated => _activated;

  /// Release web skips App Check so the demo can run without reCAPTCHA.
  bool get isRequiredForAiRequests => kDebugMode || !kIsWeb;

  Future<void> ensureActivated() async {
    if (!isRequiredForAiRequests) {
      _activated = false;
      _activationError = null;
      return;
    }
    if (_activated) return;

    try {
      if (kDebugMode) {
        await FirebaseAppCheck.instance.activate(
          providerWeb: WebDebugProvider(),
          providerAndroid: const AndroidDebugProvider(),
          providerApple: const AppleDebugProvider(),
        );
      } else {
        await FirebaseAppCheck.instance.activate();
      }
      _activated = true;
      _activationError = null;
    } catch (error) {
      _activated = false;
      _activationError = error;
      rethrow;
    }
  }

  void throwIfNotActivated() {
    if (!isRequiredForAiRequests || _activated) return;
    final error = _activationError;
    if (error != null) {
      throw error;
    }
    throw StateError(
      'Firebase App Check is not initialized. AI requests are blocked.',
    );
  }
}
