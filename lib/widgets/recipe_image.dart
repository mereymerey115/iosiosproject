import 'package:flutter/material.dart';

class RecipeImage extends StatelessWidget {
  final String url;
  final BoxFit fit;

  const RecipeImage(this.url, {super.key, this.fit = BoxFit.cover});

  Widget _placeholder(BuildContext context, {bool loading = false}) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      color: colors.primary.withValues(alpha: .08),
      alignment: Alignment.center,
      child: loading
          ? const SizedBox.square(
        dimension: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      )
          : Icon(Icons.restaurant, color: colors.primary, size: 36),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _placeholder(context);

    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _placeholder(context, loading: true);
      },
      errorBuilder: (context, _, __) => _placeholder(context),
    );
  }
}