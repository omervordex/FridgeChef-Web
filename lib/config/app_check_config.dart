/// Public App Check configuration for FridgeChef Web.
///
/// The reCAPTCHA Enterprise site key is a public identifier, not a secret.
/// Supply it at compile time for production web builds:
/// `--dart-define=APP_CHECK_RECAPTCHA_SITE_KEY=YOUR_PUBLIC_SITE_KEY`
///
/// Do not invent a site key. Create one in Google Cloud reCAPTCHA Enterprise
/// and register it in Firebase Console → App Check.
class AppCheckConfig {
  AppCheckConfig._();

  static const recaptchaEnterpriseSiteKey = String.fromEnvironment(
    'APP_CHECK_RECAPTCHA_SITE_KEY',
  );
}
