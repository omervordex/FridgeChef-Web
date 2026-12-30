// Auth-aware route guards for FridgeChef.
//
// Public routes stay reachable during first-run and sign-in. Every other
// application route requires a restored, signed-in session.

const authPublicPaths = <String>{
  '/splash',
  '/onboarding',
  '/login',
  '/register',
};

bool isAuthPublicPath(String path) => authPublicPaths.contains(path);

/// Converts browser hash URLs such as `/#/home` into the in-app path `/home`.
///
/// Flutter's hash strategy normally reports `/home`, but a raw browser URI can
/// still arrive with the route in the fragment. Auth checks must use the same
/// path the router actually opens.
Uri canonicalizeAuthUri(Uri uri) {
  var path = uri.path;
  var query = uri.queryParameters;

  if ((path.isEmpty || path == '/') && uri.fragment.isNotEmpty) {
    final raw = uri.fragment.startsWith('/') ? uri.fragment : '/${uri.fragment}';
    final fragmentUri = Uri.tryParse(raw);
    if (fragmentUri != null) {
      path = fragmentUri.path.isEmpty ? '/' : fragmentUri.path;
      if (fragmentUri.queryParameters.isNotEmpty) {
        query = fragmentUri.queryParameters;
      }
    }
  }

  if (path.isEmpty) path = '/';
  if (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return Uri(
    path: path,
    queryParameters: query.isEmpty ? null : query,
  );
}

String canonicalizeAuthPath(String path) => canonicalizeAuthUri(Uri.parse(path)).path;

/// Allows only in-app destinations after login or session restore.
bool isSafeAuthReturnPath(String? path) {
  if (path == null || path.isEmpty) return false;
  if (!path.startsWith('/') || path.startsWith('//')) return false;

  final uri = Uri.tryParse(path);
  if (uri == null || uri.hasScheme) return false;
  final canonical = canonicalizeAuthUri(uri);
  if (isAuthPublicPath(canonical.path)) return false;
  return true;
}

String authenticatedAuthDestination(Uri uri) {
  final from = canonicalizeAuthUri(uri).queryParameters['from'];
  if (isSafeAuthReturnPath(from)) return canonicalizeAuthPath(from!);
  return '/home';
}

String loginPathFor(Uri uri) {
  final canonical = canonicalizeAuthUri(uri);
  final from = canonical.path.isEmpty ? '/home' : canonical.path;
  if (!isSafeAuthReturnPath(from)) return '/login';
  return Uri(path: '/login', queryParameters: {'from': from}).toString();
}

String splashPathFor(Uri uri) {
  final canonical = canonicalizeAuthUri(uri);
  final from = canonical.path.isEmpty ? '/home' : canonical.path;
  if (!isSafeAuthReturnPath(from)) return '/splash';
  return Uri(path: '/splash', queryParameters: {'from': from}).toString();
}

/// Returns a redirect target, or null when the current route may stay.
String? resolveAuthRedirect({
  required bool authReady,
  required bool loggedIn,
  required Uri uri,
}) {
  uri = canonicalizeAuthUri(uri);
  final path = uri.path.isEmpty ? '/' : uri.path;

  // Wait for Firebase/desktop session restore before treating a missing
  // user as signed out. Keep splash and onboarding visible during that wait.
  if (!authReady) {
    if (path == '/splash' || path == '/onboarding') return null;
    return splashPathFor(uri);
  }

  if (!loggedIn) {
    if (isAuthPublicPath(path) || path == '/') return null;
    return loginPathFor(uri);
  }

  if (path == '/login' || path == '/register') {
    return authenticatedAuthDestination(uri);
  }

  return null;
}
