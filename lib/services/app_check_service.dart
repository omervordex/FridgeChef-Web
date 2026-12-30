import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import '../config/app_check_config.dart';

/// Initializes Firebase App Check before any Firebase AI Logic request.
///
/// Debug / local development uses the official App Check debug provider.
/// Production web uses reCAPTCHA Enterprise with a public site key.
/// App Check is never silently disabled in production.
class AppCheckService {
  AppCheckService._();
  static final instance = AppCheckService._();

  bool _activated = false;
  Object? _activationError;

  bool get isActivated => _activated;

  Future<void> ensureActivated() async {
    if (_activated) return;

    try {
      if (kDebugMode) {
        await FirebaseAppCheck.instance.activate(
          providerWeb: WebDebugProvider(),
          providerAndroid: const AndroidDebugProvider(),
          providerApple: const AppleDebugProvider(),
        );
      } else if (kIsWeb) {
        final siteKey = AppCheckConfig.recaptchaEnterpriseSiteKey.trim();
        if (siteKey.isEmpty) {
          throw StateError(
            'Missing APP_CHECK_RECAPTCHA_SITE_KEY. Provide the public '
            'reCAPTCHA Enterprise site key for production web builds.',
          );
        }
        await FirebaseAppCheck.instance.activate(
          providerWeb: ReCaptchaEnterpriseProvider(siteKey),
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
    if (_activated) return;
    final error = _activationError;
    if (error != null) {
      throw error;
    }
    throw StateError(
      'Firebase App Check is not initialized. AI requests are blocked.',
    );
  }
}
