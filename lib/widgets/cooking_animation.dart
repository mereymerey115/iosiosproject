import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../theme/app_theme.dart';

enum CookAction {
  chop,
  boil,
  fry,
  grill,
  bake,
  mix,
  knead,
  pour,
  season,
  chill,
  serve,
  prep,
}

extension CookActionLabel on CookAction {
  String get label {
    switch (this) {
      case CookAction.chop:
        return 'Chopping';
      case CookAction.boil:
        return 'Boiling';
      case CookAction.fry:
        return 'Frying';
      case CookAction.grill:
        return 'Grilling';
      case CookAction.bake:
        return 'Baking';
      case CookAction.mix:
        return 'Mixing';
      case CookAction.knead:
        return 'Kneading';
      case CookAction.pour:
        return 'Pouring';
      case CookAction.season:
        return 'Seasoning';
      case CookAction.chill:
        return 'Chilling';
      case CookAction.serve:
        return 'Serving';
      case CookAction.prep:
        return 'Adding ingredients';
    }
  }
}

const Map<CookAction, List<String>> _keywords = {
  CookAction.bake: ['bake', 'baking', 'oven', 'roast', 'preheat'],
  CookAction.boil: ['boil', 'simmer', 'poach', 'blanch', 'steam'],
  CookAction.fry: [
    'fry', 'fried', 'stir-fry', 'sauté', 'saute', 'skillet', 'pan!',
    'sear', 'wok', 'heat oil', 'heat the oil', 'heat olive oil',
  ],
  CookAction.grill: ['grill', 'barbecue', 'bbq', 'broil', 'skewer'],
  CookAction.chop: [
    'chop', 'slice', 'dice', 'cut', 'mince', 'grate', 'peel', 'julienne',
  ],
  CookAction.mix: [
    'mix', 'stir', 'whisk', 'combine', 'blend', 'toss', 'beat', 'fold',
    'mash',
  ],
  CookAction.knead: ['knead', 'dough', 'roll out', 'shape', 'form into'],
  CookAction.pour: ['pour', 'drizzle', 'ladle', 'spread', 'sauce', 'glaze'],
  CookAction.season: [
    'season', 'salt!', 'sprinkle', 'spice', 'pepper!',
  ],
  CookAction.chill: [
    'refrigerate', 'fridge', 'chill', 'freeze', 'cool', 'marinate',
  ],
  CookAction.serve: ['serve', 'garnish', 'enjoy', 'plate', 'decorate'],
};

CookAction detectAction(String step) {
  final text = step.toLowerCase();

  var best = CookAction.prep;
  var bestIndex = 1 << 30;
  var bestLength = 0;

  _keywords.forEach((action, words) {
    for (final raw in words) {
      final whole = raw.endsWith('!');
      final word = whole ? raw.substring(0, raw.length - 1) : raw;
      final pattern = RegExp(
        '\\b${RegExp.escape(word)}${whole ? '\\b' : ''}',
      );
      final match = pattern.firstMatch(text);
      if (match == null) continue;

      final better = match.start < bestIndex ||
          (match.start == bestIndex && word.length > bestLength);

      if (better) {
        best = action;
        bestIndex = match.start;
        bestLength = word.length;
      }
    }
  });

  return best;
}
CookAction actionFor(Recipe recipe, int index) {
  if (index < recipe.stepActions.length) {
    final chosen = recipe.stepActions[index];
    for (final action in CookAction.values) {
      if (action.name == chosen) return action;
    }
  }
  return detectAction(recipe.instructions[index]);
}

extension CookActionIcon on CookAction {
  IconData get icon {
    switch (this) {
      case CookAction.chop:
        return Icons.content_cut;
      case CookAction.boil:
        return Icons.soup_kitchen;
      case CookAction.fry:
        return Icons.egg_outlined;
      case CookAction.grill:
        return Icons.outdoor_grill;
      case CookAction.bake:
        return Icons.cake_outlined;
      case CookAction.mix:
        return Icons.blender_outlined;
      case CookAction.knead:
        return Icons.back_hand_outlined;
      case CookAction.pour:
        return Icons.water_drop_outlined;
      case CookAction.season:
        return Icons.grain;
      case CookAction.chill:
        return Icons.ac_unit;
      case CookAction.serve:
        return Icons.room_service_outlined;
      case CookAction.prep:
        return Icons.kitchen_outlined;
    }
  }
}
class CookingAnimation extends StatefulWidget {
  final CookAction action;
  final double size;
  final bool showLabel;

  const CookingAnimation({
    super.key,
    required this.action,
    this.size = 220,
    this.showLabel = true,
  });

  @override
  State<CookingAnimation> createState() => _CookingAnimationState();
}

class _CookingAnimationState extends State<CookingAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => CustomPaint(
              painter: _KitchenPainter(
                action: widget.action,
                t: _controller.value,
                isDark: isDark,
              ),
            ),
          ),
        ),
        if (widget.showLabel) ...[
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              widget.action.label,
              key: ValueKey(widget.action),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _KitchenPainter extends CustomPainter {
  _KitchenPainter({
    required this.action,
    required this.t,
    required this.isDark,
  });

  final CookAction action;

  final double t;
  final bool isDark;

  static const _steel = Color(0xFF9AA5B1);
  static const _steelDark = Color(0xFF5F6B78);
  static const _wood = Color(0xFFB07A4F);
  static const _carrot = Color(0xFFF08A24);
  static const _fire = Color(0xFFFF7A1A);
  static const _flameCore = Color(0xFFFFD166);

  double get _wave => math.sin(t * math.pi * 2);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 200;
    canvas.save();
    canvas.translate(
      (size.width - 200 * scale) / 2,
      (size.height - 200 * scale) / 2,
    );
    canvas.scale(scale);

    canvas.drawCircle(
      const Offset(100, 100),
      96,
      Paint()
        ..color = (isDark ? AppColors.saffron : AppColors.terracotta)
            .withValues(alpha: isDark ? .10 : .08),
    );

    switch (action) {
      case CookAction.chop:
        _chop(canvas);
      case CookAction.boil:
        _boil(canvas);
      case CookAction.fry:
        _fry(canvas);
      case CookAction.grill:
        _grill(canvas);
      case CookAction.bake:
        _bake(canvas);
      case CookAction.mix:
        _mix(canvas);
      case CookAction.knead:
        _knead(canvas);
      case CookAction.pour:
        _pour(canvas);
      case CookAction.season:
        _season(canvas);
      case CookAction.chill:
        _chill(canvas);
      case CookAction.serve:
        _serve(canvas);
      case CookAction.prep:
        _prep(canvas);
    }

    canvas.restore();
  }

  void _flames(Canvas canvas, double y, List<double> xs) {
    for (var i = 0; i < xs.length; i++) {
      final flicker = .75 + .25 * math.sin(t * math.pi * 8 + i * 1.7);
      final h = 22 * flicker;
      final x = xs[i];

      final outer = Path()
        ..moveTo(x - 9, y)
        ..quadraticBezierTo(x - 10, y - h * .6, x, y - h)
        ..quadraticBezierTo(x + 10, y - h * .6, x + 9, y)
        ..close();
      canvas.drawPath(outer, Paint()..color = _fire);

      final inner = Path()
        ..moveTo(x - 4, y)
        ..quadraticBezierTo(x - 5, y - h * .35, x, y - h * .55)
        ..quadraticBezierTo(x + 5, y - h * .35, x + 4, y)
        ..close();
      canvas.drawPath(inner, Paint()..color = _flameCore);
    }
  }

  void _steam(Canvas canvas, double baseY, List<double> xs) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < xs.length; i++) {
      final phase = (t + i / xs.length) % 1;
      final y = baseY - phase * 30;
      paint.color = (isDark ? Colors.white : _steelDark)
          .withValues(alpha: (1 - phase) * .45);

      final path = Path()..moveTo(xs[i], y);
      for (var k = 1; k <= 4; k++) {
        path.quadraticBezierTo(
          xs[i] + (k.isEven ? -6 : 6),
          y - k * 6 + 3,
          xs[i],
          y - k * 6,
        );
      }
      canvas.drawPath(path, paint);
    }
  }

  void _chop(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromLTRBR(25, 140, 175, 162, const Radius.circular(8)),
      Paint()..color = _wood,
    );

    final knifeX = 50 + t * 100;
    final lift = -(math.sin(t * math.pi * 10).abs()) * 22;

    for (var x = 42.0; x < knifeX - 10; x += 12) {
      final jump = (knifeX - x < 24) ? lift * .15 : 0.0;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 133 + jump), width: 9, height: 14),
        Paint()..color = _carrot,
      );
      canvas.drawCircle(
        Offset(x, 133 + jump),
        2,
        Paint()..color = const Color(0xFFFFC078),
      );
    }

    final carrot = Path()
      ..moveTo(knifeX + 4, 126)
      ..lineTo(160, 129)
      ..quadraticBezierTo(170, 133, 160, 137)
      ..lineTo(knifeX + 4, 140)
      ..close();
    canvas.drawPath(carrot, Paint()..color = _carrot);
    final leaves = Paint()
      ..color = AppColors.basil
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(166, 133), const Offset(182, 122), leaves);
    canvas.drawLine(const Offset(166, 133), const Offset(184, 134), leaves);

    final y = lift;
    canvas.drawRRect(
      RRect.fromLTRBR(knifeX - 4, 70 + y, knifeX + 6, 96 + y,
          const Radius.circular(4)),
      Paint()..color = AppColors.cocoa,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(knifeX - 20, 94 + y, knifeX + 22, 138 + y,
          const Radius.circular(4)),
      Paint()..color = _steel,
    );
    canvas.drawLine(
      Offset(knifeX - 20, 136 + y),
      Offset(knifeX + 22, 136 + y),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      Offset(knifeX + 12, 102 + y),
      3,
      Paint()..color = _steelDark,
    );
  }

  void _boil(Canvas canvas) {
    _flames(canvas, 188, [70, 100, 130]);

    final body = Paint()..color = AppColors.terracotta;
    canvas.drawRRect(
      RRect.fromLTRBR(45, 92, 155, 166, const Radius.circular(16)),
      body,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(36, 84, 164, 98, const Radius.circular(7)),
      Paint()..color = const Color(0xFFC4553A),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(26, 104, 46, 114, const Radius.circular(5)),
      body,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(154, 104, 174, 114, const Radius.circular(5)),
      body,
    );

    for (var i = 0; i < 7; i++) {
      final phase = (t * 1.6 + i / 7) % 1;
      final x = 58 + i * 14 + math.sin(phase * math.pi * 4 + i) * 4;
      final y = 86 - phase * 45;
      canvas.drawCircle(
        Offset(x, y),
        3 + phase * 5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF7CC6FE).withValues(alpha: 1 - phase),
      );
    }

    _steam(canvas, 40, [75, 100, 125]);
  }

  void _fry(Canvas canvas) {
    _flames(canvas, 186, [72, 100, 128]);

    canvas.drawLine(
      const Offset(150, 140),
      const Offset(194, 126),
      Paint()
        ..color = AppColors.cocoa
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(98, 146), width: 120, height: 40),
      Paint()..color = const Color(0xFF2F2F33),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(98, 142), width: 104, height: 30),
      Paint()..color = const Color(0xFF4A4A52),
    );

    final wobble = _wave * 2;
    final white = Path()
      ..addOval(Rect.fromCenter(
        center: Offset(96 + wobble, 140),
        width: 54 + wobble * 2,
        height: 20,
      ));
    canvas.drawPath(white, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(98 + wobble, 137),
      8,
      Paint()..color = const Color(0xFFFFB703),
    );

    for (var i = 0; i < 6; i++) {
      final phase = (t * 2 + i / 6) % 1;
      final x = 52 + i * 18.0;
      final y = 132 - math.sin(phase * math.pi) * (18 + i % 3 * 8);
      canvas.drawCircle(
        Offset(x, y),
        2.2,
        Paint()..color = _flameCore.withValues(alpha: 1 - phase * .6),
      );
    }

    _steam(canvas, 112, [80, 112]);
  }

  void _bake(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromLTRBR(38, 46, 162, 172, const Radius.circular(14)),
      Paint()..color = isDark ? const Color(0xFF6D6875) : const Color(0xFFE9E3DA),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(38, 46, 162, 74, const Radius.circular(14)),
      Paint()..color = isDark ? const Color(0xFF55505C) : const Color(0xFFD6CEC3),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(60 + i * 20.0, 60),
        5,
        Paint()..color = AppColors.cocoa,
      );
    }

    final glow = .55 + .45 * (0.5 + 0.5 * math.sin(t * math.pi * 4));
    final window = RRect.fromLTRBR(54, 86, 146, 156, const Radius.circular(10));
    canvas.drawRRect(window, Paint()..color = const Color(0xFF3B2A20));
    canvas.drawRRect(
      window,
      Paint()..color = _fire.withValues(alpha: .35 * glow),
    );

    final rise = Curves.easeInOut.transform(t < .5 ? t * 2 : 2 - t * 2);
    final top = 140 - 22 * rise;
    canvas.drawRRect(
      RRect.fromLTRBR(72, 148, 128, 152, const Radius.circular(2)),
      Paint()..color = _steelDark,
    );
    final cake = Path()
      ..moveTo(76, 148)
      ..lineTo(76, top + 8)
      ..quadraticBezierTo(100, top - 10, 124, top + 8)
      ..lineTo(124, 148)
      ..close();
    canvas.drawPath(cake, Paint()..color = const Color(0xFFE9B872));

    _steam(canvas, 40, [70, 100, 130]);
  }

  void _mix(Canvas canvas) {
    final angle = t * math.pi * 2;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 110), width: 112, height: 30),
      Paint()..color = const Color(0xFFF6D7A7),
    );
    final swirl = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFE0B470);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCenter(
          center: const Offset(100, 110),
          width: 30.0 + i * 26,
          height: 8.0 + i * 6,
        ),
        angle + i,
        2.2,
        false,
        swirl,
      );
    }

    final tip = Offset(100 + math.cos(angle) * 30, 112 + math.sin(angle) * 8);
    final handleEnd = Offset(128 + math.cos(angle) * 12, 34);
    canvas.drawLine(
      tip,
      handleEnd,
      Paint()
        ..color = _wood
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: tip, width: 18, height: 10),
      Paint()..color = _wood,
    );

    final bowl = Path()
      ..moveTo(40, 112)
      ..quadraticBezierTo(44, 172, 100, 172)
      ..quadraticBezierTo(156, 172, 160, 112)
      ..close();
    canvas.drawPath(bowl, Paint()..color = AppColors.basil);
    canvas.drawLine(
      const Offset(52, 132),
      const Offset(148, 132),
      Paint()
        ..color = Colors.white.withValues(alpha: .35)
        ..strokeWidth = 4,
    );
  }

  void _grill(Canvas canvas) {
    _flames(canvas, 186, [60, 85, 110, 135]);

    final bars = Paint()
      ..color = const Color(0xFF3A3A40)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final x = 45.0 + i * 22;
      canvas.drawLine(Offset(x, 134), Offset(x, 162), bars);
    }
    canvas.drawLine(const Offset(36, 150), const Offset(164, 150), bars);

    final flip = math.cos(t * math.pi * 2);
    final lift = (1 - flip.abs()) * 28;
    canvas.save();
    canvas.translate(100, 132 - lift);
    canvas.scale(1, flip.abs().clamp(.15, 1.0).toDouble());
    final steak = Path()
      ..moveTo(-42, 0)
      ..quadraticBezierTo(-46, -22, -12, -20)
      ..quadraticBezierTo(30, -26, 42, -6)
      ..quadraticBezierTo(46, 14, 6, 14)
      ..quadraticBezierTo(-38, 16, -42, 0)
      ..close();
    canvas.drawPath(
      steak,
      Paint()..color = flip > 0 ? const Color(0xFFB5523B) : const Color(0xFF8E3B2A),
    );
    final marks = Paint()
      ..color = const Color(0xFF4A1F14)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
        Offset(i * 15.0 - 8, -14),
        Offset(i * 15.0 + 8, 8),
        marks,
      );
    }
    canvas.restore();

    _steam(canvas, 96, [70, 100, 130]);
  }

  void _knead(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromLTRBR(25, 150, 175, 170, const Radius.circular(8)),
      Paint()..color = _wood,
    );

    final press = math.sin(t * math.pi * 4).abs();
    final squash = 1 - press * .28;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(100, 150 - 22 * squash),
        width: 96 + press * 30,
        height: 46 * squash,
      ),
      Paint()..color = const Color(0xFFF3DDB3),
    );

    final hand = Paint()..color = const Color(0xFFE8B48A);
    for (final side in [-1, 1]) {
      final x = 100 + side * 22.0;
      final y = 78 + press * 26;
      canvas.drawRRect(
        RRect.fromLTRBR(x - 16, y, x + 16, y + 34, const Radius.circular(14)),
        hand,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(x - 10, y - 26, x + 10, y + 6, const Radius.circular(8)),
        Paint()..color = AppColors.terracotta,
      );
    }

    for (var i = 0; i < 8; i++) {
      final phase = (t * 2 + i / 8) % 1;
      final x = 40 + i * 16.0;
      final y = 140 - phase * 30;
      canvas.drawCircle(
        Offset(x, y),
        2,
        Paint()..color = Colors.white.withValues(alpha: (1 - phase) * .8),
      );
    }
  }

  void _pour(Canvas canvas) {
    final level = Curves.easeOut.transform(t);
    final bowl = Path()
      ..moveTo(50, 120)
      ..quadraticBezierTo(54, 176, 110, 176)
      ..quadraticBezierTo(166, 176, 170, 120)
      ..close();
    canvas.drawPath(bowl, Paint()..color = AppColors.basil);
    canvas.save();
    canvas.clipPath(bowl);
    canvas.drawRect(
      Rect.fromLTRB(40, 172 - 46 * level, 180, 180),
      Paint()..color = const Color(0xFFFFE8C2),
    );
    canvas.restore();

    final tilt = .55 + .1 * math.sin(t * math.pi * 2);
    canvas.save();
    canvas.translate(62, 64);
    canvas.rotate(tilt);
    canvas.drawRRect(
      RRect.fromLTRBR(-22, -30, 22, 30, const Radius.circular(8)),
      Paint()..color = _steel,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-22, -30, 22, -14, const Radius.circular(8)),
      Paint()..color = const Color(0xFFFFE8C2),
    );
    canvas.drawArc(
      const Rect.fromLTRB(-36, -14, -10, 16),
      math.pi / 2,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = _steelDark,
    );
    canvas.restore();

    final stream = Path()
      ..moveTo(84, 48)
      ..quadraticBezierTo(106, 60, 108, 120 + 50 * (1 - level));
    canvas.drawPath(
      stream,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFE8C2),
    );

    for (var i = 0; i < 4; i++) {
      final phase = (t * 3 + i / 4) % 1;
      final dx = (i.isEven ? -1 : 1) * phase * 18;
      canvas.drawCircle(
        Offset(108 + dx, 172 - 46 * level - math.sin(phase * math.pi) * 14),
        2.5,
        Paint()..color = const Color(0xFFFFE8C2).withValues(alpha: 1 - phase),
      );
    }
  }

  void _season(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 158), width: 140, height: 34),
      Paint()..color = isDark ? const Color(0xFFDDD5CC) : Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 150), width: 76, height: 26),
      Paint()..color = AppColors.terracotta,
    );

    final shake = math.sin(t * math.pi * 8);
    canvas.save();
    canvas.translate(100 + shake * 8, 62);
    canvas.rotate(math.pi + shake * .25);
    canvas.drawRRect(
      RRect.fromLTRBR(-18, -30, 18, 26, const Radius.circular(10)),
      Paint()..color = isDark ? const Color(0xFFEDE7E0) : const Color(0xFFF6F1EA),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-18, 14, 18, 30, const Radius.circular(6)),
      Paint()..color = _steel,
    );
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(
        Offset(i * 7.0, 24),
        1.8,
        Paint()..color = _steelDark,
      );
    }
    canvas.restore();

    for (var i = 0; i < 12; i++) {
      final phase = (t * 2.5 + i / 12) % 1;
      final x = 100 + shake * 8 + (i % 5 - 2) * 6 + phase * (i.isEven ? 6 : -6);
      final y = 40 + phase * 100;
      canvas.drawCircle(
        Offset(x, y),
        1.8,
        Paint()
          ..color = (i % 3 == 0 ? const Color(0xFF3A3A40) : _steelDark)
              .withValues(alpha: 1 - phase * .5),
      );
    }
  }

  void _chill(Canvas canvas) {
    final bowl = Path()
      ..moveTo(46, 126)
      ..quadraticBezierTo(50, 178, 100, 178)
      ..quadraticBezierTo(150, 178, 154, 126)
      ..close();
    canvas.drawPath(bowl, Paint()..color = const Color(0xFF7CC6FE));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 124), width: 116, height: 20),
      Paint()..color = const Color(0xFFBFE3FF),
    );
    canvas.drawCircle(const Offset(100, 112), 6, Paint()..color = _steelDark);

    final flake = Paint()
      ..color = const Color(0xFF4EA8DE)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final phase = (t + i / 6) % 1;
      final cx = 40 + i * 24.0 + math.sin(phase * math.pi * 2 + i) * 6;
      final cy = 16 + phase * 90;
      final r = 6.0 + (i % 3) * 2;
      for (var k = 0; k < 3; k++) {
        final a = phase * math.pi * 2 + k * math.pi / 3;
        canvas.drawLine(
          Offset(cx + math.cos(a) * r, cy + math.sin(a) * r),
          Offset(cx - math.cos(a) * r, cy - math.sin(a) * r),
          flake,
        );
      }
    }

    final level = 1 - Curves.easeInOut.transform(t);
    canvas.drawRRect(
      RRect.fromLTRBR(168, 60, 180, 150, const Radius.circular(6)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(171, 146 - 70 * level, 177, 150, const Radius.circular(3)),
      Paint()..color = const Color(0xFF4EA8DE),
    );
    canvas.drawCircle(
      const Offset(174, 154),
      9,
      Paint()..color = const Color(0xFF4EA8DE),
    );
  }

  void _serve(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 140), width: 150, height: 44),
      Paint()..color = isDark ? const Color(0xFFDDD5CC) : Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 140), width: 150, height: 44),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _steel,
    );

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 128), width: 80, height: 34),
      Paint()..color = AppColors.terracotta,
    );
    canvas.drawCircle(const Offset(86, 122), 7, Paint()..color = AppColors.basil);
    canvas.drawCircle(const Offset(112, 120), 6, Paint()..color = AppColors.basil);
    canvas.drawCircle(const Offset(100, 132), 5, Paint()..color = _flameCore);

    for (var i = 0; i < 5; i++) {
      final a = t * math.pi * 2 + i * math.pi * 2 / 5;
      final center = Offset(100 + math.cos(a) * 78, 100 + math.sin(a) * 44);
      final s = 5 + 3 * math.sin(t * math.pi * 6 + i);
      _sparkle(canvas, center, s);
    }

    _steam(canvas, 98, [84, 100, 116]);
  }

  void _sparkle(Canvas canvas, Offset c, double s) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..lineTo(c.dx + s * .3, c.dy - s * .3)
      ..lineTo(c.dx + s, c.dy)
      ..lineTo(c.dx + s * .3, c.dy + s * .3)
      ..lineTo(c.dx, c.dy + s)
      ..lineTo(c.dx - s * .3, c.dy + s * .3)
      ..lineTo(c.dx - s, c.dy)
      ..lineTo(c.dx - s * .3, c.dy - s * .3)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.saffron);
  }

  void _prep(Canvas canvas) {
    const colors = [
      AppColors.terracotta,
      AppColors.basil,
      _flameCore,
      _carrot,
    ];

    for (var i = 0; i < 4; i++) {
      final phase = (t + i / 4) % 1;
      final x = 70 + i * 20.0 + math.sin(phase * math.pi * 2 + i) * 6;
      final y = 20 + phase * 100;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(phase * math.pi * 2);
      canvas.drawRRect(
        RRect.fromLTRBR(-7, -7, 7, 7, const Radius.circular(4)),
        Paint()..color = colors[i],
      );
      canvas.restore();
    }

    final bowl = Path()
      ..moveTo(40, 118)
      ..quadraticBezierTo(44, 176, 100, 176)
      ..quadraticBezierTo(156, 176, 160, 118)
      ..close();
    canvas.drawPath(bowl, Paint()..color = AppColors.saffron);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 118), width: 120, height: 16),
      Paint()..color = const Color(0xFFD98A3D),
    );
  }

  @override
  bool shouldRepaint(covariant _KitchenPainter old) =>
      old.t != t || old.action != action || old.isDark != isDark;
}