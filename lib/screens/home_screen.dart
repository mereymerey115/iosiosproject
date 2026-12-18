import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/recipe_store.dart';
import '../widgets/cooking_animation.dart';
import '../widgets/featured_carousel.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_views.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();
    final colors = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: () => context.read<RecipeStore>().loadRecipes(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Culinary Kitchen',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: colors.primary,
                          ),
                        ),
                        const Text('What are we cooking today?'),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Theme',
                    onPressed: () =>
                        context.read<RecipeStore>().toggleTheme(),
                    icon: Icon(
                      store.isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (text) =>
                    context.read<RecipeStore>().onSearchChanged(text),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search pasta, chicken, beef…',
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: RecipeStore.categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final type = RecipeStore.categories[index];
                  return Center(
                    child: ChoiceChip(
                      label: Text(type),
                      selected: store.category == type,
                      onSelected: (_) =>
                          context.read<RecipeStore>().selectCategory(type),
                    ),
                  );
                },
              ),
            ),
          ),

          ..._content(context, store),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, RecipeStore store) {
    void retry() => context.read<RecipeStore>().loadRecipes();

    switch (store.status) {
      case LoadStatus.loading:
        return const [
          SliverFillRemaining(hasScrollBody: false, child: LoadingView()),
        ];

      case LoadStatus.error:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: ErrorView(
              message: store.error ?? 'Something went wrong.',
              onRetry: retry,
            ),
          ),
        ];

      case LoadStatus.success:
        final recipes = store.recipes;

        if (recipes.isEmpty) {
          return const [
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                title: 'Nothing found',
                subtitle: 'Try another word or category.',
                action: CookAction.mix,
              ),
            ),
          ];
        }

        return [
          if (store.offline)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: OfflineBanner(onRetry: retry),
              ),
            ),
          if (!store.isFiltered) ...[
            const SliverToBoxAdapter(child: _SectionTitle('Chef\'s picks')),
            SliverToBoxAdapter(
              child: FeaturedCarousel(recipes: store.featured),
            ),
          ],
          SliverToBoxAdapter(
            child: _SectionTitle(
              store.isFiltered
                  ? '${recipes.length} recipes found'
                  : 'All recipes',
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
                    (context, index) => RecipeCard(recipe: recipes[index]),
                childCount: recipes.length,
              ),
            ),
          ),
        ];
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
    );
  }
}