# FridgeChef

Yaz okulu mobil programlama projesi / Summer school Flutter project.

Kullanıcı evindeki malzemeleri ekler, TheMealDB üzerinden uygun tarifleri % match ile görür, favorilere kaydeder.

## Features / Özellikler

- Firebase Authentication (email/password)
- Firestore Pantry + Favorites
- TheMealDB API (search, category, ingredient filter, detail)
- Ingredient match % + missing ingredients
- Material 3 UI (light/dark)
- Onboarding + Profile
- Firebase Hosting (web)

## Setup / Kurulum

```bash
flutter pub get
flutter run -d chrome
```

### Firebase

1. Project: `proje1xqc`
2. Authentication → Email/Password enable
3. Firestore created + rules deployed (`firestore.rules`)
4. FlutterFire options: `lib/firebase_options.dart`

Deploy rules:

```bash
firebase deploy --only firestore:rules
```

## Run web / Web çalıştır

```bash
flutter run -d chrome
```

## Build & Hosting

```bash
flutter build web
firebase deploy --only hosting
```

Hosting public folder: `build/web` (see `firebase.json`)

## Folder structure / Klasör yapısı

```
lib/
 ├── api/           # TheMealDB client
 ├── data/          # Ingredient catalog
 ├── models/
 ├── providers/
 ├── screens/
 ├── services/
 ├── widgets/
 └── main.dart
```

## Firestore schema

```
users/{userId}/pantry/{ingredientId}
  name, category, quantity

users/{userId}/favorites/{mealId}
  mealId, mealName, image, date
```
