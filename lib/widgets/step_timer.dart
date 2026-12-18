import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

int? minutesInStep(String step) {
  final match = RegExp(
    r'(\d+)(?:\s*(?:-|–|to)\s*(\d+))?\s*(?:minutes?|mins?)\b',
    caseSensitive: false,
  ).firstMatch(step);

  if (match == null) return null;

  final value = int.tryParse(match.group(2) ?? match.group(1)!);
  if (value == null || value <= 0 || value > 240) return null;
  return value;
}

class StepTimer extends StatefulWidget {
  final int minutes;

  const StepTimer({super.key, required this.minutes});

  @override
  State<StepTimer> createState() => _StepTimerState();
}

class _StepTimerState extends State<StepTimer> {
  late Duration _left = Duration(minutes: widget.minutes);
  Timer? _timer;

  bool get _running => _timer?.isActive ?? false;
  bool get _done => _left == Duration.zero;

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left.inSeconds <= 1) {
        _timer?.cancel();
        HapticFeedback.heavyImpact();
        setState(() => _left = Duration.zero);
        return;
      }
      setState(() => _left -= const Duration(seconds: 1));
    });
    setState(() {});
  }

  void _pause() {
    _timer?.cancel();
    setState(() {});
  }

  void _reset() {
    _timer?.cancel();
    setState(() => _left = Duration(minutes: widget.minutes));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _format(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final total = widget.minutes * 60;
    final progress = total == 0 ? 0.0 : 1 - _left.inSeconds / total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 74,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 600),
                    builder: (_, value, __) => CircularProgressIndicator(
                      value: value,
                      strokeWidth: 7,
                      backgroundColor: colors.primary.withValues(alpha: .15),
                    ),
                  ),
                  Center(
                    child: Text(
                      _done ? '✓' : _format(_left),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _done ? 'Time is up!' : 'Step timer · ${widget.minutes} min',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (!_done)
                        FilledButton.tonalIcon(
                          onPressed: _running ? _pause : _start,
                          icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                          label: Text(_running ? 'Pause' : 'Start'),
                        ),
                      TextButton.icon(
                        onPressed: _reset,
                        icon: const Icon(Icons.replay),
                        label: const Text('Reset'),
                      ),
                    ],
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