import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/catalog.dart';

const forest = Color(0xff154c3a),
    lime = Color(0xffd4ef9d),
    ink = Color(0xff1c332b),
    lavender = Color(0xffddd4f6);

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 35});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: lime,
      borderRadius: BorderRadius.circular(size * .33),
    ),
    child: CustomPaint(painter: _BrandPainter()),
  );
}

class _BrandPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 40, s.height / 40);
    final p = Paint()
      ..color = forest
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8;
    for (var i = 0; i < 3; i++) {
      final x = 8.0 + i * 5;
      c.drawPath(
        Path()
          ..moveTo(x, 26)
          ..cubicTo(x + 1, 19, x + 7, 21, x + 10, 12),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_BrandPainter old) => false;
}

class OrbitArt extends CustomPainter {
  const OrbitArt();
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width * .54, s.height * .5);
    final scale = math.min(s.width / 165, s.height / 148);
    c.scale(scale);
    c.rotate(-.39);
    // A twisted torus projected as closed meridian curves.
    for (var i = 0; i < 80; i++) {
      final u = i * 2 * math.pi / 80, path = Path();
      for (var j = 0; j <= 100; j++) {
        final v = j * 2 * math.pi / 100;
        final tube = 18 + 4 * math.sin(3 * u);
        final radius = 49 + tube * math.cos(v);
        final x = radius * math.cos(u),
            y =
                radius * math.sin(u) * .65 +
                (tube * math.sin(v) + 12 * math.sin(2 * u)) * .9;
        if (j == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.05
          ..color = Color.lerp(
            const Color(0xff557d5b),
            const Color(0xffdbf6a3),
            (.5 + .5 * math.cos(u + .7)),
          )!,
      );
    }
  }

  @override
  bool shouldRepaint(OrbitArt old) => false;
}

Color gameTint(Game g) => switch (g.family) {
  'Mathematics' => const Color(0xffe5efd0),
  'Memory' => const Color(0xffe4dcf4),
  'Focus' => const Color(0xffffe8cb),
  'Logic' => const Color(0xffd5e8ed),
  'Reaction' => const Color(0xfff7d9ce),
  _ => const Color(0xffe9e2d2),
};
IconData gameIcon(Game g) => switch (g.family) {
  'Mathematics' => Icons.calculate_outlined,
  'Memory' => Icons.layers_outlined,
  'Focus' => Icons.center_focus_strong_outlined,
  'Logic' => Icons.grid_on_rounded,
  'Reaction' => Icons.bolt_rounded,
  _ => Icons.gesture_rounded,
};

class GameArt extends StatelessWidget {
  const GameArt(this.game, {super.key, this.height = 100});
  final Game game;
  final double height;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: gameTint(game)),
    child: CustomPaint(painter: _GameArt(game), child: const SizedBox.expand()),
  );
}

class _GameArt extends CustomPainter {
  const _GameArt(this.game);
  final Game game;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = true;
    p.color = Colors.black.withValues(alpha: .07);
    for (double x = 9; x < s.width; x += 12) {
      for (double y = 7; y < s.height; y += 12) {
        c.drawCircle(Offset(x, y), .75, p);
      }
    }
    c.translate(s.width / 2, s.height / 2);
    final factor = math.min(s.width / 154, s.height / 90);
    c.scale(factor);
    void card(
      double x,
      double y,
      double w,
      double h,
      double angle,
      Color face,
      Color depth,
      IconData icon,
    ) {
      c.save();
      c.translate(x, y);
      c.rotate(angle);
      final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
      c.drawRRect(
        RRect.fromRectAndRadius(
          rect.shift(const Offset(1, 5)),
          const Radius.circular(7),
        ),
        p..color = depth,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(7)),
        p..color = face,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: h * .58,
            color: depth,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(c, Offset(-painter.width / 2, -painter.height / 2));
      c.restore();
    }

    if (game.family == 'Mathematics') {
      card(-25, -8, 44, 36, -.21, const Color(0xffadc980), forest, Icons.add);
      card(12, -13, 38, 34, .14, const Color(0xffeef5cf), forest, Icons.remove);
      card(1, 16, 44, 36, -.11, const Color(0xffc9df96), forest, Icons.close);
    } else if (game.family == 'Memory') {
      card(
        -20,
        -1,
        39,
        51,
        -.30,
        const Color(0xffb09aca),
        const Color(0xff5e447f),
        Icons.circle_outlined,
      );
      card(
        1,
        -6,
        40,
        53,
        -.08,
        const Color(0xffcbbae7),
        const Color(0xff5e447f),
        Icons.change_history,
      );
      card(
        23,
        3,
        41,
        54,
        .19,
        const Color(0xffeddefb),
        const Color(0xff5e447f),
        Icons.auto_awesome,
      );
    } else if (game.family == 'Focus') {
      c.rotate(-.40);
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, 9, 10, 32),
          const Radius.circular(4),
        ),
        p..color = const Color(0xff985e30),
      );
      for (final (r, col) in [
        (28.0, 0xff985e30),
        (24.0, 0xffdf9d57),
        (19.0, 0xffffe1b2),
        (12.0, 0xffcc8a45),
        (6.0, 0xffffdda3),
      ]) {
        c.drawCircle(const Offset(0, -7), r, p..color = Color(col));
      }
    } else {
      card(
        -17,
        1,
        46,
        45,
        -.21,
        Color.lerp(gameTint(game), Colors.black, .15)!,
        const Color(0xff465c59),
        gameIcon(game),
      );
      card(
        15,
        -3,
        49,
        47,
        .16,
        gameTint(game),
        const Color(0xff465c59),
        gameIcon(game),
      );
    }
  }

  @override
  bool shouldRepaint(_GameArt old) => game != old.game;
}
