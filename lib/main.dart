import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/app_prefs_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/meal_plan_provider.dart';
import 'providers/pantry_provider.dart';
import 'providers/recipe_provider.dart';
import 'providers/shopping_list_provider.dart';
import 'providers/theme_provider.dart';
import 'router/app_router.dart';
import 'services/app_check_service.dart';
import 'services/auth_service.dart';
import 'services/camera_web_register.dart'
    if (dart.library.io) 'services/camera_web_register_stub.dart';
import 'services/gemini_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'widgets/pantry_alert_binder.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerCameraWebPlugin();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Local debug builds activate App Check. Release web skips it so the
  // university Netlify demo does not require a reCAPTCHA site key.
  try {
    await AppCheckService.instance.ensureActivated();
  } catch (_) {
    // Keep the rest of the app available. Debug AI requests still require
    // App Check to be successfully activated.
  }

  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  await AuthService.instance.ensureInitialized();
  // Wait for the first auth restoration event so a refresh does not treat a
  // persisted Firebase session as signed out.
  try {
    await AuthService.instance.authStateChanges.first.timeout(
      const Duration(seconds: 8),
    );
  } catch (_) {}
  try {
    await GeminiService.instance.ensureInitialized();
  } catch (_) {}
  await NotificationService.instance.init();

  runApp(const FridgeChefApp());
}

class FridgeChefApp extends StatefulWidget {
  const FridgeChefApp({super.key});

  @override
  State<FridgeChefApp> createState() => _FridgeChefAppState();
}

class _FridgeChefAppState extends State<FridgeChefApp> {
  late final AuthProvider _authProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _router = createAppRouter(auth: _authProvider);
  }

  @override
  void dispose() {
    _router.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider(create: (_) => PantryProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(
          create: (_) => MealPlanProvider(authService: AuthService.instance),
        ),
        ChangeNotifierProvider(
          create: (_) => ShoppingListProvider(authService: AuthService.instance),
        ),
        ChangeNotifierProvider(create: (_) => AppPrefsProvider()),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, theme, locale, _) {
          return PantryAlertBinder(
            child: MaterialApp.router(
              title: 'FridgeChef',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: theme.mode,
              locale: locale.locale,
              supportedLocales: const [
                Locale('en'),
                Locale('tr'),
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              routerConfig: _router,
            ),
          );
        },
      ),
    );
  }
}
