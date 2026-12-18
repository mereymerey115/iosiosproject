# 🍲 Culinary Kitchen

**Culinary Kitchen** is a recipe app for **iOS** (iPhone / iPad), built with
Flutter.
Find a dish, open its full step-by-step recipe, watch the video on YouTube,
and cook in a special **cooking mode** where every step is shown with an
animation of the action (chopping, boiling, frying, baking, kneading…).
Signed-in users can write **their own recipes** and choose the animation for
every step.

> Final project — **«iOS Mobile Applications Development»**


---

## 📱 Screenshots

| Home | Recipe | Cooking mode | Dark theme |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/home.png" width="200"/> | <img src="screenshots/detail.png" width="200"/> | <img src="screenshots/cooking.png" width="200"/> | <img src="screenshots/dark.png" width="200"/> |

| Sign up | Profile | Add recipe |
|:---:|:---:|:---:|
| <img src="screenshots/signup.png" width="200"/> | <img src="screenshots/profile.png" width="200"/> | <img src="screenshots/add_recipe.png" width="200"/> |

> Flutter draws the same interface on iPhone and on other devices; these
> screenshots were taken on a mobile emulator.

---

## ✨ Features

- **Recipes from a REST API**: [TheMealDB](https://www.themealdb.com/api.php).
  Every recipe has detailed steps, an ingredient list and a YouTube video.
- **Search with debounce** (450 ms) and **category filter**: Chicken, Beef,
  Seafood, Pasta, Vegetarian, Breakfast, Dessert.
- **3 UI states**: animated *Loading* → recipe feed → *Error* screen with a
  **Retry** button.
- **Recipe page**: Hero photo animation, ingredients that fly in one by one,
  "I have it" ticks with a progress bar, and a **Watch on YouTube** button.
- **Cooking mode**: steps in a `PageView`, a `CustomPainter` animation for
  each step (12 actions), a countdown timer when a step mentions minutes,
  and a progress bar.
- **Profile**: sign up / log in. The password is stored only as a SHA-256
  hash, and the session token is kept in the **iOS Keychain**
  (`flutter_secure_storage`).
- **My recipes** (profile required): add, edit and delete your own recipes.
  For every step you can **choose the animation** (or leave *Auto*).
- **Favorites** with a live badge in the navigation bar; they work offline.
- **Offline mode**: the last downloaded feed is cached on the device.
- **Dark / light theme**, saved on disk and loaded **before `runApp()`**.
- **Deep links**: `kitchen://recipe/<id>` opens a recipe.
- **Responsive**: bottom navigation on phones, `NavigationRail` and
  two-column layouts on tablets / desktop, no `RenderFlex overflow`.

### Cooking animations

| Action | Animation | Action | Animation |
|---|---|---|---|
| Chopping | knife cuts a carrot | Mixing | spoon stirs a bowl |
| Boiling | pot with bubbles and fire | Kneading | hands press dough |
| Frying | egg in a pan, oil drops | Pouring | jug pours into a bowl |
| Grilling | steak flips on the grill | Seasoning | salt shaker shakes |
| Baking | cake rises in the oven | Chilling | snowflakes + thermometer |
| Serving | plate with sparkles | Adding ingredients | food falls into a bowl |

The app finds the action from the **first verb** of the step
(`detectAction`), or uses the one the author chose (`actionFor`).

---

## ✅ Exam criteria → where to find them

| Criterion | Where in the code |
|---|---|
| Folder structure `models/ providers/ services/ screens/ widgets/` | `lib/` |
| 3+ connected screens, Navigator | `main_shell.dart` → `recipe_detail_screen.dart` → `cooking_mode_screen.dart` |
| Hero / PageView / Pull-to-Refresh | `recipe_card.dart`, `featured_carousel.dart`, `home_screen.dart` |
| Single store with `ChangeNotifier` | `providers/recipe_store.dart` |
| Real-time sync (badge updates at once) | Favorites badge in `main_shell.dart` |
| `context.watch` in `build`, `context.read` in handlers | `recipe_card.dart`, `main_shell.dart` |
| New list instead of changing the old one + `notifyListeners()` | `toggleFavorite`, `saveMyRecipe`, `deleteMyRecipe` |
| HTTP requests to a REST API | `services/recipe_api.dart` |
| `(json['…'] as num).toDouble()` | `Recipe.fromJson` in `models/recipe.dart` |
| Loading → Success → Error + Retry | `home_screen.dart`, `widgets/state_views.dart` |
| `try/catch` with `SocketException` | `RecipeApi._get` |
| Theme saved and loaded before `runApp()` | `main.dart`, `services/local_storage.dart` |
| Data cached on disk with `jsonEncode` | favorites, my recipes, ticks, feed cache |
| Kill App & Restart | theme, profile, favorites and recipes come back |
| ⭐ `flutter_secure_storage` (iOS Keychain) | `services/auth_service.dart` |
| ⭐ Deep linking | `main.dart` (`kitchen://recipe/<id>`) |
| ⭐ Live search with debounce | `RecipeStore.onSearchChanged` |
| ⭐ Splash screen | `flutter_native_splash` in `pubspec.yaml` |

---

## 🗂 Architecture

```
lib/
├── main.dart                     # prefs + session loaded before runApp, Provider, deep links
├── models/
│   ├── recipe.dart               # Recipe.fromMealDb / fromJson / toJson
│   └── user_profile.dart
├── providers/
│   └── recipe_store.dart         # the only ChangeNotifier store
├── services/
│   ├── recipe_api.dart           # TheMealDB client (http)
│   ├── auth_service.dart         # profile, SHA-256 hash, secure token
│   └── local_storage.dart        # SharedPreferences + jsonEncode
├── screens/
│   ├── main_shell.dart           # navigation + badges
│   ├── home_screen.dart
│   ├── recipe_detail_screen.dart
│   ├── cooking_mode_screen.dart
│   ├── add_recipe_screen.dart    # form + animation picker
│   ├── my_recipes_screen.dart
│   ├── favorites_screen.dart
│   └── profile_screen.dart       # sign up / log in / settings
├── widgets/
│   ├── cooking_animation.dart    # 12 CustomPainter animations
│   ├── step_timer.dart
│   ├── featured_carousel.dart
│   ├── recipe_card.dart
│   ├── recipe_image.dart
│   ├── video_button.dart         # opens YouTube (url_launcher)
│   └── state_views.dart          # Loading / Error / Empty / Offline
└── theme/
    └── app_theme.dart
```

---

## 📦 Dependencies

| Package | Why |
|---|---|
| `provider` | global state (`ChangeNotifier`) |
| `http` | REST API requests |
| `shared_preferences` | theme, favorites, recipes, cache |
| `flutter_secure_storage` | password hash + session token (iOS Keychain) |
| `crypto` | SHA-256 |
| `url_launcher` | opens YouTube videos |
| `app_links` | deep links |
| `flutter_native_splash` (dev) | splash screen |
| `flutter_lints` (dev) | lint rules |

---

## 🚀 Run on iPhone (iOS)

Requirements: **macOS + Xcode**, Flutter SDK, CocoaPods.

```bash
flutter pub get
cd ios && pod install && cd ..
open -a Simulator              # start the iPhone simulator
flutter run -d iPhone          # or pick the simulator in Xcode / IDE
flutter test
```

To run on a real iPhone: open `ios/Runner.xcworkspace` in Xcode,
choose your Apple ID in **Signing & Capabilities**, connect the phone and
press **Run**.

### iOS settings (`ios/Runner/Info.plist`)

```xml
<!-- Deep links: kitchen://recipe/<id> -->
<key>FlutterDeepLinkingEnabled</key>
<false/>
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLName</key>
    <string>kz.culinary.kitchen</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>kitchen</string>
    </array>
  </dict>
</array>

<!-- Lets the app open YouTube videos in the YouTube app -->
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>youtube</string>
  <string>https</string>
</array>
```

Test the deep link in the simulator:
`xcrun simctl openurl booted "kitchen://recipe/52772"`

On iOS the password hash and the session token are kept in the
**Keychain** (`flutter_secure_storage`).

<details>
<summary>Also runs on Android</summary>

`android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<queries>
    <intent>
        <action android:name="android.intent.action.VIEW" />
        <data android:scheme="https" />
    </intent>
</queries>
```

Run: `flutter run -d emulator-5554`
</details>

---

## 🔄 "Kill App & Restart" test

1. Switch to the dark theme, create a profile, add a recipe,
   save 2 favorites and tick some ingredients.
2. Close the app completely (on iPhone: swipe up and swipe the app away)
   and open it again.
3. Theme, profile, my recipes, favorites and ticks are restored from disk.
4. Turn off the internet and pull to refresh: the cached feed is shown in
   offline mode; with a filter you get the Error screen with **Retry**.

---

## 🧪 Tests

`test/recipe_test.dart` checks:
- `fromJson` turns an `int` rating into a `double`;
- `toJson → fromJson` keeps the data (disk cache);
- the cooking action is found from the step text;
- TheMealDB recipe is split into steps, ingredients and a video;
- the chosen animation wins over the automatic one;
- timer minutes are found in a step.