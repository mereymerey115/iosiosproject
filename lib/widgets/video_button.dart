import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/recipe.dart';

Future<void> openRecipeVideo(BuildContext context, Recipe recipe) async {
  final messenger = ScaffoldMessenger.of(context);

  var opened = false;
  try {
    opened = await launchUrl(
      recipe.videoUri,
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }

  if (!opened) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open YouTube.')),
    );
  }
}

class VideoButton extends StatelessWidget {
  final Recipe recipe;

  const VideoButton({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFF0033).withValues(alpha: .08),
      child: ListTile(
        onTap: () => openRecipeVideo(context, recipe),
        leading: const Icon(
          Icons.play_circle_fill,
          color: Color(0xFFFF0033),
          size: 38,
        ),
        title: const Text(
          'Watch on YouTube',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          recipe.hasOwnVideo
              ? 'Video recipe: "${recipe.name}"'
              : 'Search videos for "${recipe.name}"',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.open_in_new),
      ),
    );
  }
}