class Recipe {
  final int id;
  final String name;
  final String image;
  final String cuisine;
  final String category;
  final String difficulty;
  final int prepMinutes;
  final int cookMinutes;
  final int servings;
  final int calories;
  final double rating;
  final int reviewCount;
  final List<String> ingredients;
  final List<String> instructions;
  final List<String> tags;
  final List<String> mealTypes;

  final List<String> stepActions;

  final String video;

  final String author;

  const Recipe({
    required this.id,
    required this.name,
    required this.image,
    required this.cuisine,
    required this.difficulty,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.servings,
    required this.calories,
    required this.rating,
    required this.reviewCount,
    required this.ingredients,
    required this.instructions,
    required this.tags,
    required this.mealTypes,
    this.category = '',
    this.stepActions = const [],
    this.video = '',
    this.author = '',
  });

  int get totalMinutes => prepMinutes + cookMinutes;

  bool get isMine => id < 0;

  bool get isPartial => !isMine && instructions.isEmpty;

  String get subtitle {
    final parts = [cuisine, category]
        .where((part) => part.isNotEmpty && part != 'Unknown')
        .toSet()
        .toList();
    return parts.isEmpty ? 'Recipe' : parts.join(' · ');
  }

  Uri get videoUri {
    final own = Uri.tryParse(video.trim());
    if (video.trim().isNotEmpty && own != null && own.hasScheme) return own;

    return Uri.https('www.youtube.com', '/results', {
      'search_query': '$name recipe',
    });
  }

  bool get hasOwnVideo => video.trim().isNotEmpty;

  String get link => 'kitchen://recipe/$id';

  factory Recipe.fromMealDb(Map<String, dynamic> json, {String category = ''}) {
    final ingredients = <String>[];
    for (var i = 1; i <= 20; i++) {
      final ingredient = (json['strIngredient$i'] as String? ?? '').trim();
      final measure = (json['strMeasure$i'] as String? ?? '').trim();
      if (ingredient.isNotEmpty) {
        ingredients.add('$measure $ingredient'.trim());
      }
    }

    final steps = splitSteps(json['strInstructions'] as String? ?? '');
    final minutes = steps.fold<int>(0, (sum, step) => sum + _minutesIn(step));
    final realCategory = json['strCategory'] as String? ?? category;

    return Recipe(
      id: int.tryParse('${json['idMeal']}') ?? 0,
      name: (json['strMeal'] as String? ?? 'Untitled recipe').trim(),
      image: json['strMealThumb'] as String? ?? '',
      cuisine: json['strArea'] as String? ?? '',
      category: realCategory,
      difficulty: steps.length <= 4
          ? 'Easy'
          : steps.length <= 8
          ? 'Medium'
          : 'Hard',
      prepMinutes: 0,
      cookMinutes: minutes,
      servings: 0,
      calories: 0,
      rating: 0,
      reviewCount: 0,
      ingredients: ingredients,
      instructions: steps,
      tags: (json['strTags'] as String? ?? '')
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList(),
      mealTypes: realCategory.isEmpty ? const [] : [realCategory],
      video: json['strYoutube'] as String? ?? '',
    );
  }

  static List<String> splitSteps(String raw) {
    final lines = raw
        .replaceAll('\r', '\n')
        .split(RegExp(r'\n+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final steps = <String>[];
    for (var line in lines) {
      if (RegExp(r'^(step\s*)?\d+[.):]?$', caseSensitive: false)
          .hasMatch(line)) {
        continue;
      }
      line = line.replaceFirst(
        RegExp(r'^(step\s*)?\d+\s*[.):\-]\s*', caseSensitive: false),
        '',
      );
      if (line.isNotEmpty) steps.add(line);
    }

    if (steps.length == 1) {
      final sentences = steps.first
          .split(RegExp(r'(?<=[.!?])\s+'))
          .where((s) => s.trim().isNotEmpty)
          .toList();
      if (sentences.length > 3) {
        final grouped = <String>[];
        for (var i = 0; i < sentences.length; i += 3) {
          final end = i + 3 > sentences.length ? sentences.length : i + 3;
          grouped.add(sentences.sublist(i, end).join(' '));
        }
        return grouped;
      }
    }

    return steps;
  }

  static int _minutesIn(String step) {
    final match = RegExp(
      r'(\d+)(?:\s*(?:-|–|to)\s*(\d+))?\s*(?:minutes?|mins?)\b',
      caseSensitive: false,
    ).firstMatch(step);
    if (match == null) return 0;
    return int.tryParse(match.group(2) ?? match.group(1)!) ?? 0;
  }

  static List<String> _strings(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList();
  }

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? 'Untitled recipe',
      image: json['image'] as String? ?? '',
      cuisine: json['cuisine'] as String? ?? '',
      category: json['category'] as String? ?? '',
      difficulty: json['difficulty'] as String? ?? 'Easy',
      prepMinutes: (json['prepTimeMinutes'] as num?)?.toInt() ?? 0,
      cookMinutes: (json['cookTimeMinutes'] as num?)?.toInt() ?? 0,
      servings: (json['servings'] as num?)?.toInt() ?? 0,
      calories: (json['caloriesPerServing'] as num?)?.toInt() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      ingredients: _strings(json['ingredients']),
      instructions: _strings(json['instructions']),
      tags: _strings(json['tags']),
      mealTypes: _strings(json['mealType']),
      stepActions: _strings(json['stepActions']),
      video: json['youtube'] as String? ?? '',
      author: json['author'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'image': image,
    'cuisine': cuisine,
    'category': category,
    'difficulty': difficulty,
    'prepTimeMinutes': prepMinutes,
    'cookTimeMinutes': cookMinutes,
    'servings': servings,
    'caloriesPerServing': calories,
    'rating': rating,
    'reviewCount': reviewCount,
    'ingredients': ingredients,
    'instructions': instructions,
    'tags': tags,
    'mealType': mealTypes,
    'stepActions': stepActions,
    'youtube': video,
    'author': author,
  };
}