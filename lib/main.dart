import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/user_profile.dart';
import 'providers/recipe_store.dart';
import 'screens/main_shell.dart';
import 'screens/recipe_detail_screen.dart';
import 'services/auth_service.dart';
import 'services/local_storage.dart';
import 'services/recipe_api.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorage(prefs);
  final auth = AuthService(prefs);

  UserProfile? user;
  try {
    user = await auth.restore();
  } catch (_) {
    user = null;
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => RecipeStore(
        api: RecipeApi(),
        storage: storage,
        auth: auth,
        user: user,
      )..loadRecipes(),
      child: const CulinaryKitchenApp(),
    ),
  );
}

class CulinaryKitchenApp extends StatefulWidget {
  const CulinaryKitchenApp({super.key});

  @override
  State<CulinaryKitchenApp> createState() => _CulinaryKitchenAppState();
}

class _CulinaryKitchenAppState extends State<CulinaryKitchenApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _links;

  @override
  void initState() {
    super.initState();

    try {
      _links = AppLinks().uriLinkStream.listen(_openLink, onError: (_) {});
    } catch (_) {
    }
  }

  void _openLink(Uri uri) {
    if (uri.scheme != 'kitchen') return;

    final parts = [uri.host, ...uri.pathSegments]
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.length < 2 || parts[0] != 'recipe') return;

    final id = int.tryParse(parts[1]);
    if (id == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => RecipeLinkScreen(recipeId: id)),
      );
    });
  }

  @override
  void dispose() {
    _links?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<RecipeStore, bool>((store) => store.isDark);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Culinary Kitchen',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const MainShell(),
    );
  }
}