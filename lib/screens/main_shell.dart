import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/recipe_store.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'my_recipes_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const _pages = [
    HomeScreen(),
    MyRecipesScreen(),
    FavoritesScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();
    final wide = MediaQuery.sizeOf(context).width >= 840;

    Widget badge(int count, IconData icon) {
      return Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(icon),
      );
    }

    final icons = <Widget>[
      const Icon(Icons.restaurant_menu),
      const Icon(Icons.menu_book_outlined),
      badge(store.favoritesCount, Icons.favorite_border),
      Icon(store.isLoggedIn ? Icons.person : Icons.person_outline),
    ];
    const labels = ['Recipes', 'My recipes', 'Favorites', 'Profile'];

    final body = IndexedStack(
      index: store.tab,
      children: List.generate(_pages.length, (index) {
        return TickerMode(
          enabled: index == store.tab,
          child: _pages[index],
        );
      }),
    );

    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: store.tab,
                onDestinationSelected: (index) =>
                    context.read<RecipeStore>().setTab(index),
                labelType: NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Icon(
                    Icons.soup_kitchen,
                    size: 34,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                destinations: List.generate(
                  labels.length,
                      (i) => NavigationRailDestination(
                    icon: icons[i],
                    label: Text(labels[i]),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: store.tab,
        onDestinationSelected: (index) =>
            context.read<RecipeStore>().setTab(index),
        destinations: List.generate(
          labels.length,
              (i) => NavigationDestination(icon: icons[i], label: labels[i]),
        ),
      ),
    );
  }
}