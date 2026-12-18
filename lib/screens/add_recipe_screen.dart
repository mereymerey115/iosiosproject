import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../providers/recipe_store.dart';
import '../widgets/cooking_animation.dart';
import '../widgets/recipe_image.dart';

class AddRecipeScreen extends StatefulWidget {
  final Recipe? initial;

  const AddRecipeScreen({super.key, this.initial});

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
  static const _difficulties = ['Easy', 'Medium', 'Hard'];
  static const _categories = [
    'Breakfast',
    'Chicken',
    'Beef',
    'Seafood',
    'Pasta',
    'Vegetarian',
    'Dessert',
    'Side',
  ];

  final _form = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _cuisine;
  late final TextEditingController _image;
  late final TextEditingController _video;
  late final TextEditingController _prep;
  late final TextEditingController _cook;
  late final TextEditingController _servings;
  late final TextEditingController _calories;

  final List<TextEditingController> _ingredients = [];
  final List<TextEditingController> _steps = [];

  final Map<TextEditingController, CookAction?> _stepAction = {};

  String _category = '';

  String _difficulty = 'Easy';
  bool _saving = false;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();

    final r = widget.initial;

    _name = TextEditingController(text: r?.name ?? '');
    _cuisine = TextEditingController(text: r?.cuisine ?? '');
    _image = TextEditingController(text: r?.image ?? '');
    _video = TextEditingController(text: r?.video ?? '');
    _prep = TextEditingController(text: r == null ? '' : '${r.prepMinutes}');
    _cook = TextEditingController(text: r == null ? '' : '${r.cookMinutes}');
    _servings = TextEditingController(text: r == null ? '' : '${r.servings}');
    _calories = TextEditingController(text: r == null ? '' : '${r.calories}');

    if (r != null && _difficulties.contains(r.difficulty)) {
      _difficulty = r.difficulty;
    }
    _category = r?.category ?? '';

    final ingredients = r?.ingredients ?? const <String>['', ''];
    final steps = r?.instructions ?? const <String>[''];

    for (final text in ingredients) {
      _ingredients.add(TextEditingController(text: text));
    }
    for (var i = 0; i < steps.length; i++) {
      final controller = TextEditingController(text: steps[i]);
      _steps.add(controller);

      final chosen = r != null && i < r.stepActions.length
          ? r.stepActions[i]
          : '';
      CookAction? picked;
      for (final action in CookAction.values) {
        if (action.name == chosen) picked = action;
      }
      _stepAction[controller] = picked;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _cuisine,
      _image,
      _video,
      _prep,
      _cook,
      _servings,
      _calories,
      ..._ingredients,
      ..._steps,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int _number(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  void _addLine(List<TextEditingController> list) {
    setState(() => list.add(TextEditingController()));
  }

  void _removeLine(List<TextEditingController> list, int index) {
    final controller = list.removeAt(index);
    _stepAction.remove(controller);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);

    final ingredients = _ingredients
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
    final steps = <String>[];
    final stepActions = <String>[];
    for (final controller in _steps) {
      final text = controller.text.trim();
      if (text.isEmpty) continue;
      steps.add(text);
      stepActions.add(_stepAction[controller]?.name ?? '');
    }

    if (ingredients.isEmpty || steps.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Add at least one ingredient and one step.'),
        ),
      );
      return;
    }

    final store = context.read<RecipeStore>();
    final navigator = Navigator.of(context);
    final old = widget.initial;
    final author = store.user;

    if (author == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Create a profile to add recipes.')),
      );
      return;
    }

    setState(() => _saving = true);

    final recipe = Recipe(
      id: old?.id ?? store.newLocalId(),
      name: _name.text.trim(),
      image: _image.text.trim(),
      cuisine: _cuisine.text.trim().isEmpty ? 'Homemade' : _cuisine.text.trim(),
      category: _category,
      difficulty: _difficulty,
      prepMinutes: _number(_prep),
      cookMinutes: _number(_cook),
      servings: _number(_servings) < 1 ? 1 : _number(_servings),
      calories: _number(_calories),
      rating: old?.rating ?? 0,
      reviewCount: old?.reviewCount ?? 0,
      ingredients: ingredients,
      instructions: steps,
      stepActions: stepActions,
      tags: const ['My recipe'],
      mealTypes: _category.isEmpty ? const [] : [_category],
      video: _video.text.trim(),
      author: author.name,
    );

    try {
      await store.saveMyRecipe(recipe);
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text('$e')));
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _editing ? 'Recipe updated ✓' : '"${recipe.name}" added to My recipes ✓',
        ),
      ),
    );
    navigator.pop(recipe);
  }

  Widget _title(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _numberField(TextEditingController controller, String label,
      IconData icon) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }

  Widget _animationPicker(TextEditingController controller) {
    final colors = Theme.of(context).colorScheme;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (_, value, __) {
        final detected = detectAction(value.text);
        final chosen = _stepAction[controller];
        final shown = chosen ?? detected;

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: CookingAnimation(
                  key: ValueKey(shown),
                  action: shown,
                  size: 64,
                  showLabel: false,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<CookAction?>(
                  key: ValueKey('pick-${identityHashCode(controller)}-$chosen'),
                  initialValue: chosen,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Animation for this step',
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem<CookAction?>(
                      value: null,
                      child: Text(
                        'Auto · ${detected.label}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final action in CookAction.values)
                      DropdownMenuItem<CookAction?>(
                        value: action,
                        child: Row(
                          children: [
                            Icon(action.icon, size: 18, color: colors.primary),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                action.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (action) =>
                      setState(() => _stepAction[controller] = action),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _lines({
    required String title,
    required List<TextEditingController> items,
    required String hint,
    required bool isSteps,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _addLine(items),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
        ),
        ...List.generate(items.length, (index) {
          final controller = items[index];

          return Padding(
            key: ObjectKey(controller),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: colors.primary,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: controller,
                        minLines: isSteps ? 3 : 1,
                        maxLines: isSteps ? 8 : 1,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(hintText: hint),
                      ),
                      if (isSteps) _animationPicker(controller),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  onPressed: items.length <= 1
                      ? null
                      : () => _removeLine(items, index),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit recipe' : 'New recipe'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _image,
                    builder: (_, value, __) {
                      final url = value.text.trim();
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: SizedBox(
                          height: 170,
                          child: url.startsWith('http')
                              ? RecipeImage(url)
                              : const Center(
                            child: CookingAnimation(
                              action: CookAction.prep,
                              size: 150,
                              showLabel: false,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  _title('About the dish'),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Recipe name *',
                      prefixIcon: Icon(Icons.restaurant),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Enter the recipe name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cuisine,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Cuisine (Kazakh, Italian…)',
                      prefixIcon: Icon(Icons.public),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _image,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Photo link (optional)',
                      hintText: 'https://…',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      if (text.isEmpty || text.startsWith('http')) return null;
                      return 'The link must start with http';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _video,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'YouTube video (optional)',
                      hintText: 'https://youtu.be/…',
                      prefixIcon: Icon(Icons.smart_display_outlined),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      if (text.isEmpty) return null;
                      final ok = text.startsWith('http') &&
                          (text.contains('youtube.com') ||
                              text.contains('youtu.be'));
                      return ok ? null : 'Paste a YouTube link';
                    },
                  ),

                  _title('Difficulty'),
                  SegmentedButton<String>(
                    segments: [
                      for (final d in _difficulties)
                        ButtonSegment(value: d, label: Text(d)),
                    ],
                    selected: {_difficulty},
                    onSelectionChanged: (selection) =>
                        setState(() => _difficulty = selection.first),
                  ),

                  _title('Time & portions'),
                  Row(
                    children: [
                      Expanded(
                        child: _numberField(
                            _prep, 'Prep, min', Icons.timer_outlined),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _numberField(_cook, 'Cook, min',
                            Icons.local_fire_department_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _numberField(
                            _servings, 'Servings', Icons.people_outline),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _numberField(
                            _calories, 'kcal', Icons.bolt_outlined),
                      ),
                    ],
                  ),

                  _title('Category'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in _categories)
                        ChoiceChip(
                          label: Text(category),
                          selected: _category == category,
                          onSelected: (on) => setState(
                                () => _category = on ? category : '',
                          ),
                        ),
                    ],
                  ),

                  _lines(
                    title: 'Ingredients',
                    items: _ingredients,
                    hint: 'e.g. 200 g flour',
                    isSteps: false,
                  ),

                  _lines(
                    title: 'Steps',
                    items: _steps,
                    hint: 'Describe the step in detail, e.g. Chop the onion '
                        'finely, heat oil in a pan and fry it for 5 minutes '
                        'until golden.',
                    isSteps: true,
                  ),

                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.check),
                    label: Text(_editing ? 'Save changes' : 'Add recipe'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}