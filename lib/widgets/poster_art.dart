import 'package:material_ui/material_ui.dart';

import '../models/anime.dart';

/// Placeholder poster, drawn in code (no image files or internet needed).
class PosterArt extends StatelessWidget {
  const PosterArt(this.style, {super.key, this.width, this.height, this.radius = 16});

  final ArtStyle style;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _PosterPainter(style)),
      ),
    );
  }
}

class _PosterPainter extends CustomPainter {
  _PosterPainter(this.style);

  final ArtStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    // Each drawing has its own size; scale it to fill the space ("cover").
    final design = style == ArtStyle.moon ? const Size(350, 218) : const Size(128, 176);
    final sx = size.width / design.width;
    final sy = size.height / design.height;
    final scale = sx > sy ? sx : sy;
    canvas.translate(
      (size.width - design.width * scale) / 2,
      (size.height - design.height * scale) / 2,
    );
    canvas.scale(scale);

    Paint fill(int color) => Paint()..color = Color(color);
    Paint line(int color, double width) => Paint()
      ..color = Color(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    void background(int color) => canvas.drawRect(Offset.zero & design, fill(color));
    void circle(double x, double y, double r, int color) =>
        canvas.drawCircle(Offset(x, y), r, fill(color));
    void shape(List<double> p, int color) {
      final path = Path()..moveTo(p[0], p[1]);
      for (var i = 2; i < p.length; i += 2) {
        path.lineTo(p[i], p[i + 1]);
      }
      canvas.drawPath(path..close(), fill(color));
    }

    void wave(double y, double bottom, int color) {
      final path = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(32, y - 24, 64, y)
        ..quadraticBezierTo(96, y + 24, 128, y)
        ..lineTo(128, bottom)
        ..lineTo(0, bottom)
        ..close();
      canvas.drawPath(path, fill(color));
    }

    switch (style) {
      case ArtStyle.moon:
        background(0xFF24144A);
        circle(258, 70, 46, 0xFFC9B4FF);
        circle(276, 58, 40, 0xFF24144A);
        shape([0, 170, 80, 96, 132, 148, 192, 78, 292, 178, 350, 138, 350, 218, 0, 218], 0xFF4B2A8F);
        shape([0, 196, 70, 148, 150, 200, 220, 156, 350, 208, 350, 218, 0, 218], 0xFF12092A);
        circle(60, 40, 2, 0xFFFFFFFF);
        circle(130, 62, 1.5, 0xFFFFFFFF);
        circle(180, 28, 2, 0xFFFFFFFF);
      case ArtStyle.city:
        background(0xFF3B1556);
        circle(64, 74, 38, 0xFFF08BC8);
        shape([
          0, 176, 0, 112, 22, 112, 22, 92, 40, 92, 40, 132, 60, 132, 60, 104,
          84, 104, 84, 132, 102, 132, 102, 86, 128, 86, 128, 176,
        ], 0xFF140A24);
      case ArtStyle.rings:
        background(0xFF12214D);
        canvas.drawCircle(const Offset(64, 80), 46, line(0xFF7FA6FF, 3));
        canvas.drawCircle(const Offset(64, 80), 28, line(0xFFC9B4FF, 2));
        shape([64, 44, 74, 70, 102, 80, 74, 90, 64, 116, 54, 90, 26, 80, 54, 70], 0xFFE6DDFF);
      case ArtStyle.waves:
        background(0xFF0D3140);
        circle(90, 46, 20, 0xFFE9E2FF);
        wave(112, 176, 0xFF2A6C86);
        wave(140, 176, 0xFF08131F);
      case ArtStyle.eclipse:
        background(0xFF2A0B22);
        circle(64, 72, 40, 0xFFE0527E);
        circle(64, 72, 32, 0xFF12040F);
        shape([0, 176, 40, 124, 64, 152, 86, 112, 128, 176], 0xFF5A1740);
      case ArtStyle.forest:
        background(0xFF10302A);
        shape([20, 150, 42, 80, 64, 150], 0xFF2F7A63);
        shape([66, 160, 92, 64, 118, 160], 0xFF2F7A63);
        circle(60, 52, 12, 0xFFD8FFE9);
        final ground = Path()
          ..moveTo(0, 176)
          ..lineTo(0, 152)
          ..quadraticBezierTo(64, 126, 128, 152)
          ..lineTo(128, 176)
          ..close();
        canvas.drawPath(ground, fill(0xFF081712));
      case ArtStyle.ship:
        background(0xFF2B2466);
        shape([18, 82, 110, 82, 90, 108, 40, 108], 0xFFF2C879);
        shape([62, 30, 62, 80, 32, 80], 0xFFE9E2FF);
        wave(140, 176, 0xFF6A5BC4);
    }
  }

  @override
  bool shouldRepaint(_PosterPainter oldDelegate) => oldDelegate.style != style;
}
