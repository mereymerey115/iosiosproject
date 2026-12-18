import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/recipe_store.dart';
import '../widgets/cooking_animation.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_views.dart';
import 'add_recipe_screen.dart';

class MyRecipesScreen extends StatelessWidget {
  const MyRecipesScreen({super.key});

  void _openForm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddRecipeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();
    final mine = store.myRecipes;

    if (!store.isLoggedIn) {
      return EmptyView(
        title: 'Create a profile first',
        subtitle: 'Only chefs with a profile can add their own recipes. '
            'It takes 10 seconds.',
        action: CookAction.serve,
        button: FilledButton.icon(
          onPressed: () => context.read<RecipeStore>().setTab(3),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Create profile'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-recipe',
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add recipe'),
      ),
      body: mine.isEmpty
          ? EmptyView(
        title: 'Your own cookbook',
        subtitle: 'Write down your family recipes — every step will '
            'get its own cooking animation.',
        action: CookAction.prep,
        button: FilledButton.icon(
          onPressed: () => _openForm(context),
          icon: const Icon(Icons.edit_note),
          label: const Text('Add your first recipe'),
        ),
      )
          : CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
              child: Text(
                '${store.user!.name.split(' ').first}\'s recipes '
                    '(${mine.length})',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            sliver: SliverGrid(
              gridDelegate:
              const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisExtent: 250,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                    (context, index) => RecipeCard(
                  recipe: mine[index],
                  heroPrefix: 'mine',
                ),
                childCount: mine.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}