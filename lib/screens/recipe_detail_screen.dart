import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../providers/recipe_store.dart';
import '../widgets/cooking_animation.dart';
import '../widgets/recipe_image.dart';
import '../widgets/state_views.dart';
import '../widgets/video_button.dart';
import 'add_recipe_screen.dart';
import 'cooking_mode_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;
  final String heroTag;

  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    required this.heroTag,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;

  @override
  void initState() {
    super.initState();

    final count = widget.recipe.ingredients.length.clamp(0, 15).toInt();

    _intro = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500 + 90 * count),
    )..forward();

    if (widget.recipe.isPartial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context
            .read<RecipeStore>()
            .loadDetails(widget.recipe.id)
            .then((_) {
          if (mounted) _intro.forward(from: 0);
        });
      });
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Animation<double> _itemAnimation(int index, int count) {
    final start = (index / (count + 3)).clamp(0.0, .8).toDouble();
    final end = (start + .35).clamp(0.0, 1.0).toDouble();
    return CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutBack),
    );
  }

  Widget _staggered(int index, int count, Widget child) {
    final animation = _itemAnimation(index, count);

    return AnimatedBuilder(
      animation: animation,
      builder: (_, child) {
        final v = animation.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: Offset(40 * (1 - v), 0),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  Future<void> _delete(Recipe recipe) async {
    final store = context.read<RecipeStore>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete recipe?'),
        content: Text('"${recipe.name}" will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    navigator.pop();
    await store.deleteMyRecipe(recipe.id);
    messenger.showSnackBar(const SnackBar(content: Text('Recipe deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();
    final recipe = store.best(widget.recipe);
    final loading = recipe.isPartial && store.isLoadingDetails(recipe.id);
    final loadError = recipe.isPartial ? store.detailsError(recipe.id) : null;
    final colors = Theme.of(context).colorScheme;
    final liked = store.isFavorite(recipe.id);
    final ready = store.readyCount(recipe.id);

    final ingredients = _IngredientsSection(
      recipe: recipe,
      ready: ready,
      itemBuilder: (index, tile) =>
          _staggered(index, recipe.ingredients.length, tile),
    );

    final steps = _StepsSection(
      recipe: recipe,
      itemBuilder: (index, tile) => _staggered(
        index + 2,
        recipe.instructions.length + 2,
        tile,
      ),
    );

    return Scaffold(
      floatingActionButton: recipe.instructions.isEmpty
          ? null
          : FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CookingModeScreen(recipe: recipe),
          ),
        ),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Start cooking'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            actions: [
              if (recipe.isMine) ...[
                IconButton.filledTonal(
                  tooltip: 'Edit',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AddRecipeScreen(initial: recipe),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton.filledTonal(
                  tooltip: 'Delete',
                  onPressed: () => _delete(recipe),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
              IconButton.filledTonal(
                tooltip: 'Copy deep link',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: recipe.link));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Link copied: ${recipe.link}')),
                  );
                },
                icon: const Icon(Icons.link),
              ),
              IconButton.filledTonal(
                tooltip: 'Favorite',
                onPressed: () =>
                    context.read<RecipeStore>().toggleFavorite(recipe),
                icon: Icon(
                  liked ? Icons.favorite : Icons.favorite_border,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: widget.heroTag,
                child: RecipeImage(recipe.image),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.name,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        recipe.isMine
                            ? '${recipe.subtitle} · '
                            'by ${recipe.author.isEmpty ? 'me' : recipe.author}'
                            : recipe.subtitle,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (recipe.instructions.isNotEmpty)
                            _InfoChip(Icons.format_list_numbered,
                                '${recipe.instructions.length}', 'steps'),
                          if (recipe.ingredients.isNotEmpty)
                            _InfoChip(Icons.kitchen_outlined,
                                '${recipe.ingredients.length}', 'ingredients'),
                          if (recipe.totalMinutes > 0)
                            _InfoChip(Icons.timer_outlined,
                                '~${recipe.totalMinutes}', 'min'),
                          if (recipe.servings > 0)
                            _InfoChip(Icons.people_outline,
                                '${recipe.servings}', 'servings'),
                          if (recipe.calories > 0)
                            _InfoChip(Icons.bolt_outlined,
                                '${recipe.calories}', 'kcal'),
                          _InfoChip(Icons.speed, recipe.difficulty, 'level'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      VideoButton(recipe: recipe),
                      const SizedBox(height: 24),
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: LoadingView(text: 'Loading the recipe…'),
                        )
                      else if (loadError != null)
                        ErrorView(
                          message: loadError,
                          onRetry: () => context
                              .read<RecipeStore>()
                              .loadDetails(recipe.id),
                        )
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth >= 760) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: ingredients),
                                  const SizedBox(width: 24),
                                  Expanded(child: steps),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                ingredients,
                                const SizedBox(height: 24),
                                steps,
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _InfoChip(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

typedef _ItemWrapper = Widget Function(int index, Widget tile);

class _IngredientsSection extends StatelessWidget {
  final Recipe recipe;
  final int ready;
  final _ItemWrapper itemBuilder;

  const _IngredientsSection({
    required this.recipe,
    required this.ready,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final total = recipe.ingredients.length;
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Ingredients',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
            ),
            Text('$ready / $total ready'),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0.0,
              end: total == 0 ? 0.0 : ready / total,
            ),
            duration: const Duration(milliseconds: 500),
            builder: (_, value, __) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              color: colors.tertiary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap what you already have at home.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 8),
        ...List.generate(total, (index) {
          return itemBuilder(
            index,
            _IngredientTile(recipeId: recipe.id, index: index,
                text: recipe.ingredients[index]),
          );
        }),
      ],
    );
  }
}

class _IngredientTile extends StatelessWidget {
  final int recipeId;
  final int index;
  final String text;

  const _IngredientTile({
    required this.recipeId,
    required this.index,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final have = context.select<RecipeStore, bool>(
          (store) => store.hasIngredient(recipeId, index),
    );
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () =>
          context.read<RecipeStore>().toggleIngredient(recipeId, index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: have ? colors.tertiary : Colors.transparent,
                border: Border.all(
                  color: have ? colors.tertiary : colors.outline,
                  width: 2,
                ),
              ),
              child: AnimatedScale(
                scale: have ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: const Icon(Icons.check, size: 16, color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  fontSize: 15,
                  color: have
                      ? colors.onSurface.withValues(alpha: .45)
                      : colors.onSurface,
                  decoration: have
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
                child: Text(text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepsSection extends StatelessWidget {
  final Recipe recipe;
  final _ItemWrapper itemBuilder;

  const _StepsSection({required this.recipe, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Steps',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        ...List.generate(recipe.instructions.length, (index) {
          final step = recipe.instructions[index];
          final action = actionFor(recipe, index);

          return itemBuilder(
            index,
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: colors.primary,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          action.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.bold,
                            color: colors.tertiary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          step,
                          style: const TextStyle(fontSize: 15, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class RecipeLinkScreen extends StatefulWidget {
  final int recipeId;

  const RecipeLinkScreen({super.key, required this.recipeId});

  @override
  State<RecipeLinkScreen> createState() => _RecipeLinkScreenState();
}

class _RecipeLinkScreenState extends State<RecipeLinkScreen> {
  late Future<Recipe> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<RecipeStore>().findRecipe(widget.recipeId);
  }

  void _retry() {
    setState(() {
      _future = context.read<RecipeStore>().findRecipe(widget.recipeId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Recipe>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return RecipeDetailScreen(
            recipe: snapshot.data!,
            heroTag: 'link-${widget.recipeId}',
          );
        }

        return Scaffold(
          appBar: AppBar(),
          body: snapshot.hasError
              ? ErrorView(message: '${snapshot.error}', onRetry: _retry)
              : const LoadingView(text: 'Opening recipe…'),
        );
      },
    );
  }
}