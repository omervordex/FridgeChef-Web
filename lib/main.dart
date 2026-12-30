import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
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

  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  await AuthService.instance.ensureInitialized();
  // Fallback when run without --dart-define-from-file (reads local JSON / env).
  await GeminiService.instance.ensureInitialized();
  await NotificationService.instance.init();

  runApp(const FridgeChefApp());
}

class FridgeChefApp extends StatefulWidget {
  const FridgeChefApp({super.key});

  @override
  State<FridgeChefApp> createState() => _FridgeChefAppState();
}

class _FridgeChefAppState extends State<FridgeChefApp> {
  late final _router = createAppRouter();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PantryProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => MealPlanProvider()),
        ChangeNotifierProvider(create: (_) => ShoppingListProvider()),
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
