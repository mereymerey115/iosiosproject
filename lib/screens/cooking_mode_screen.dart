import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../widgets/cooking_animation.dart';
import '../widgets/step_timer.dart';
import '../widgets/video_button.dart';

class CookingModeScreen extends StatefulWidget {
  final Recipe recipe;

  const CookingModeScreen({super.key, required this.recipe});

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  final _pages = PageController();
  int _index = 0;

  List<String> get _steps => widget.recipe.instructions;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _finish() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CookingAnimation(action: CookAction.serve, size: 160),
            const SizedBox(height: 10),
            Text(
              'Bon appétit!',
              style: Theme.of(dialogContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.recipe.name} is ready.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final total = _steps.length;
    final last = _index == total - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('Step ${_index + 1} of $total'),
        actions: [
          IconButton(
            tooltip: 'Watch on YouTube',
            onPressed: () => openRecipeVideo(context, widget.recipe),
            icon: const Icon(Icons.smart_display, color: Color(0xFFFF0033)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: (_index + 1) / total),
            duration: const Duration(milliseconds: 400),
            builder: (_, value, __) => LinearProgressIndicator(
              value: value,
              minHeight: 6,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: total,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) => _StepPage(
                  step: _steps[index],
                  number: index + 1,
                  action: actionFor(widget.recipe, index),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (_index > 0)
                    OutlinedButton.icon(
                      onPressed: () => _go(_index - 1),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back'),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    style: last
                        ? FilledButton.styleFrom(
                      backgroundColor: colors.tertiary,
                      foregroundColor: colors.onTertiary,
                    )
                        : null,
                    onPressed: last ? _finish : () => _go(_index + 1),
                    icon: Icon(last ? Icons.celebration : Icons.arrow_forward),
                    label: Text(last ? 'Finish' : 'Next step'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  final String step;
  final int number;
  final CookAction action;

  const _StepPage({
    required this.step,
    required this.number,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = minutesInStep(step);
    final colors = Theme.of(context).colorScheme;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'STEP $number',
          style: TextStyle(
            color: colors.primary,
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          step,
          style: const TextStyle(fontSize: 20, height: 1.5),
        ),
        if (minutes != null) ...[
          const SizedBox(height: 18),
          StepTimer(key: ValueKey('timer-$number'), minutes: minutes),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final animationSize =
        (wide ? constraints.maxHeight * .6 : constraints.maxWidth * .62)
            .clamp(140.0, 320.0)
            .toDouble();

        final animation = CookingAnimation(
          key: ValueKey('anim-$number'),
          action: action,
          size: animationSize,
        );

        if (wide) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(child: Center(child: animation)),
                const SizedBox(width: 24),
                Expanded(child: SingleChildScrollView(child: text)),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Center(child: animation),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, child: text),
            ],
          ),
        );
      },
    );
  }
}