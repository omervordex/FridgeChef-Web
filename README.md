# FridgeChef Web

FridgeChef is a Flutter Web kitchen assistant. Users record the ingredients they already have, then discover recipes that match that pantry, cook step by step, and keep favorites, a meal plan, and a shopping list in one place.

This repository is the Web II version of FridgeChef. The default development target is Chrome.

## Purpose

Home cooks often have ingredients on hand but still struggle to decide what to make, what is missing, and what to buy next. FridgeChef turns a personal pantry into recipe suggestions with a match percentage, missing-ingredient lists, and cooking guidance.

## Target users

- People cooking at home who want to use ingredients they already own
- Users who want recipe ideas filtered by pantry match, category, cuisine, diet, or prep time
- Users who want a simple weekly meal plan and shopping list
- Users who prefer English or Turkish, and light, dark, or system theme

## Main features

The following features are implemented in the current source:

- Splash, first-run onboarding, email/password registration, login, and logout
- Protected routes: signed-out users are redirected to login, including after a browser refresh
- Responsive layout: mobile navigation below 768 px, tablet/desktop shell from 768 px
- Pantry management with category, quantity, and optional expiry date, stored in Cloud Firestore
- Add ingredients from a catalog, camera/photo scan, receipt or fridge photo import, and demo barcode lookup
- Recipe discovery from [TheMealDB](https://www.themealdb.com/), including search, category, cuisine, vegetarian filter, and pantry match %
- Recipe detail with scaled servings, ingredient checklist, substitutions, missing items, favorites, shopping-list add, meal-plan add, YouTube link, share, Cook Mode, and 3D view when a visual mapping exists
- Cook Mode with parsed cooking steps and optional timers
- Favorites stored in Cloud Firestore, with optional local collections
- Weekly meal planner and shopping list, stored locally per signed-in user
- Gemini cooking assistant, including pantry-aware suggestions
- FoodsJS / Three.js 3D dish views for mapped recipes
- Profile settings: display name, language (English/Turkish), theme, vegetarian default, and notification preference toggles
- User-facing error messages for auth, network, and configuration failures

### Current limitations

These items exist in the project but should not be treated as complete production features:

- Shopping list and meal plan data are stored in local browser storage, not Firestore
- Firestore security rules currently cover `users/{userId}/pantry` and `users/{userId}/favorites` only
- Barcode entry uses a small offline demo catalog; it is not a live barcode scanner
- Native local notifications are not available on Flutter Web; preference toggles still exist in Profile
- `SmartFridgeScreen` is implemented, but the live pantry Smart Fridge page is not wired into the app router. `/smart-fridge-preview` is a development preview route
- `google_mlkit_image_labeling` is declared in `pubspec.yaml` but is not used by the current Dart source. Ingredient recognition uses Gemini Vision

## Technologies and packages

| Area | Technology |
| --- | --- |
| App framework | Flutter Web, Dart |
| UI | Material 3, `material_ui`, `google_fonts` |
| Navigation | `go_router` |
| State | `provider` |
| Auth and cloud data | Firebase Authentication, Cloud Firestore |
| Recipes | TheMealDB HTTP API |
| AI | Firebase AI Logic (`firebase_ai`) with Gemini models |
| Local AI debug protection | Firebase App Check debug provider (`firebase_app_check`) |
| Camera / images | `camera`, `camera_web`, `image_picker`, `cached_network_image` |
| Local persistence | `shared_preferences` |
| 3D | Browser-native Three.js / FoodsJS embeds, `web`, `webview_flutter` |
| Sharing and links | `share_plus`, `url_launcher` |
| Tests and lints | `flutter_test`, `flutter_lints` |

Firebase options for this app are generated in `lib/firebase_options.dart` for project `proje1xqc`.

## Architecture

The app starts in `lib/main.dart`. Firebase and auth restoration run before the first frame. Local debug builds also activate App Check. `AuthProvider` then drives `GoRouter` redirects.

```
lib/
 ├── api/            TheMealDB client
 ├── data/           Ingredient and demo barcode catalogs
 ├── foodsjs/        FoodsJS catalog, recipe mapping, web embed
 ├── layout/         Breakpoints, desktop sidebar, AI panel, page frame
 ├── models/         Meal, ingredient, favorite, meal plan, shopping item
 ├── providers/      Auth, pantry, recipes, favorites, plan, shopping, theme, locale
 ├── recipe_3d/      Recipe 3D catalog and web embed
 ├── router/         App routes and auth redirects
 ├── screens/        Feature screens
 ├── services/       Auth, Firestore, App Check, Gemini, matching, cook-step parsing
 ├── smart_fridge/   Smart Fridge catalog and web embed
 ├── theme/          Colors, type, spacing, motion
 ├── widgets/        Shared UI
 ├── firebase_options.dart
 └── main.dart
```

High-level flow:

1. Splash restores the Firebase session and onboarding state.
2. Signed-out users can open splash, onboarding, login, and register only.
3. Signed-in users enter the shell: dashboard/discover, pantry, favorites, planner, shopping list, 3D dishes, assistant, and profile.
4. Pantry and favorites sync with Firestore for the current user.
5. Recipe suggestions are loaded from TheMealDB and scored against the pantry.

On Flutter Web, authentication uses Firebase Auth with local persistence. A desktop REST auth fallback exists for macOS only.

## Firebase setup

1. Create or open a Firebase project. The checked-in FlutterFire config uses project ID `proje1xqc`.
2. Enable **Authentication → Sign-in method → Email/Password**.
3. Create a Cloud Firestore database.
4. Deploy the included rules:

```bash
firebase deploy --only firestore:rules
```

5. Confirm `lib/firebase_options.dart` matches the Firebase project used for local runs.
6. If you create a new Firebase project, regenerate options with FlutterFire CLI and replace `lib/firebase_options.dart`.

Current Firestore paths used by the app:

```
users/{userId}/pantry/{ingredientId}
  name, category, quantity, expiryDate?

users/{userId}/favorites/{mealId}
  mealId, mealName, image, date
```

Users can read and write only their own documents when `request.auth.uid == userId`.

## Gemini AI configuration

FridgeChef no longer calls the Gemini Developer API with a client-side API key. Chat, ingredient scan, pantry photo import, and Cook Now use **Firebase AI Logic** (`FirebaseAI.googleAI()`). The web bundle does not need `GEMINI_API_KEY`.

The university Netlify demo does **not** use reCAPTCHA Enterprise and does **not** require `APP_CHECK_RECAPTCHA_SITE_KEY`. Release web builds skip App Check activation so the hosted site can load without a reCAPTCHA site key. Gemini requests still go through Firebase AI Logic (`FirebaseAI.googleAI()`), not a client Gemini API key.

Firebase Authentication stays enabled. Signed-out users are still redirected to login.

### Firebase Console setup

1. Open project `proje1xqc` in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Firebase AI Logic** and choose the **Gemini Developer API** backend.
3. Keep **Authentication → Sign-in method → Email/Password** enabled.
4. Add the Netlify hostname to **Authentication → Settings → Authorized domains**.
5. For this university demo, App Check for **Firebase AI Logic** is left **Unenforced** (monitoring only). Firebase documents this as a temporary option until **21 January 2027**. After that date Firebase re-enforces App Check and it cannot be unenforced.
6. For local Chrome development, run a debug build, copy the App Check debug token from the browser console, and register it under **App Check → Apps → Manage debug tokens**.

The previously used Gemini API key should be rotated or revoked in Google AI Studio / Google Cloud, because older web bundles could embed it.

### Local development

Debug builds (`flutter run -d chrome`) activate the official App Check debug provider (`WebDebugProvider`). The installed `firebase_app_check` package sets the web debug flag itself, so `web/index.html` does not enable debug mode for production.

After the first local run, register the printed debug token in the Firebase Console if local AI requests fail App Check checks.

### Production web builds

Release web builds do not activate App Check and do not need a reCAPTCHA site key:

```bash
flutter build web --release
```

If Firebase AI Logic is disabled, or if a configured Gemini model refuses requests that lack a valid App Check token, assistant, scan, import, and Cook Now show a configuration or request error. Some commonly abused models can still return `403 PERMISSION_DENIED` unless App Check is enforced and the request includes a valid token.

### Known university-demo limitation

Firebase strongly recommends enforcing App Check before a public release. This hosted demo skips reCAPTCHA so it can be published without a site key. That is weaker abuse protection, and it is temporary: Firebase will re-enforce App Check for AI Logic on 21 January 2027. After that date, a production attestation provider such as reCAPTCHA Enterprise will be required for hosted web AI requests.

## Local installation and run

Requirements:

- Flutter SDK compatible with Dart `^3.12.2`
- Chrome
- A Firebase project with Email/Password auth, Firestore, and Firebase AI Logic
- A registered App Check debug token for local Chrome AI requests, if App Check rejects the debug session

```bash
cd /Users/omervordex/Downloads/FridgeChef-Web
flutter pub get
flutter run -d chrome
```

The workspace default for visual development is Chrome. Hash routes are used, for example `/#/home` and `/#/login`.

To produce a release web build:

```bash
flutter build web --release
```

The output is written to `build/web`.

## Tests and analyzer

```bash
flutter test
flutter analyze
```

The `test/` folder currently covers auth redirects, recipe detail, Cook Mode step parsing, Hero uniqueness, shopping list, profile, mobile navigation, FoodsJS / 3D catalogs, user-facing errors, and user-scoped local kitchen data.

## Netlify deployment

Netlify builds a Flutter Web release and publishes `build/web`. The build command is `bash tool/netlify_build.sh`, defined in `netlify.toml`. It runs:

```bash
flutter build web --release
```

No reCAPTCHA site key and no `APP_CHECK_RECAPTCHA_SITE_KEY` environment variable are required. All other routes fall back to `/index.html` with HTTP 200.

The GitHub repository is connected to the Netlify site `fridgechefvordex`. After a successful production deploy, the live URL is `https://fridgechefvordex.netlify.app`.

Firebase Hosting remains configured in `firebase.json`, but this release is not deployed there. `https://proje1xqc.web.app` still serves an older build and is not the current source.

## AI tools used during development

Cursor was used as an AI coding assistant while implementing and reviewing FridgeChef-Web.

Generated or edited code was checked against the actual source, then verified with:

- `flutter analyze`
- `flutter test`
- Manual Chrome runs of the main user journey, including signed-out route protection

Gemini, through Firebase AI Logic, is an in-app runtime service for chat, ingredient recognition, pantry import, and Cook Now suggestions. It is separate from the development assistant. AI output in the product is treated as a suggestion: scan and import screens let the user review detected ingredients before saving them to the pantry.

## Manual testing guide

Use a real account created through Register. This README does not include shared credentials.

1. Open the app in Chrome. Confirm splash, then onboarding on a first visit.
2. Register with name, email, and password, or log in with an existing account.
3. While signed out, open `/#/home`, `/#/pantry`, and `/#/profile`. Each should redirect to login. Refresh `/#/home` while signed out and confirm the login screen remains.
4. Add pantry items from the catalog. Optionally try photo scan or receipt import, then review detected items before saving.
5. Open Home / Discover and confirm recipe cards show a pantry match percentage.
6. Open a recipe. Check ingredients, missing items, servings, favorite, shopping list, and meal plan actions.
7. Start Cook Mode and confirm Step 1 is a cooking instruction, not serving metadata.
8. Open Favorites, Meal Plan, Shopping List, 3D Dishes, and the AI assistant.
9. Change language and theme in Profile, then log out. Confirm protected pages redirect to login.

## License and academic use

This project is submitted as a university Web II Flutter Web application. Recipe data comes from TheMealDB. 3D dish visuals use the bundled FoodsJS / Three.js assets and are visual stand-ins, not photographs of the recipe.
