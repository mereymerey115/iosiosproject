import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/recipe_store.dart';
import '../widgets/cooking_animation.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_views.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<RecipeStore>().favorites;

    if (favorites.isEmpty) {
      return EmptyView(
        title: 'No favorite recipes yet',
        subtitle: 'Tap ♡ on any recipe — it will be saved on this device '
            'and work even offline.',
        action: CookAction.serve,
        button: FilledButton(
          onPressed: () => context.read<RecipeStore>().setTab(0),
          child: const Text('Find recipes'),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Text(
              'My favorites (${favorites.length})',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 250,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
                  (context, index) => RecipeCard(
                recipe: favorites[index],
                heroPrefix: 'fav',
              ),
              childCount: favorites.length,
            ),
          ),
        ),
      ],
    );
  }
}