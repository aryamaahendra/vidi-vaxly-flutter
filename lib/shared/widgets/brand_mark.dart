import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Renders the Vidi-Vaxly clinical cross + dot mark in Classic style.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _BrandMarkPainter(tokens: tokens)),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.tokens});

  final AppVisualTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    // Scale from the 36x36 reference viewBox to the target widget size.
    canvas.save();
    canvas.scale(size.width / 36.0, size.height / 36.0);
    _paintClassic(canvas);
    canvas.restore();
  }

  void _paintClassic(Canvas canvas) {
    const rect = Rect.fromLTWH(1.5, 1.5, 31, 31);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(tokens.brandMarkRadius),
    );

    final bgPaint = Paint()..color = tokens.classicBrandBg;
    final borderPaint = Paint()
      ..color = tokens.classicBrandInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75;

    canvas.drawRRect(rrect, bgPaint);
    canvas.drawRRect(rrect, borderPaint);

    final crossPaint = Paint()
      ..color = tokens.classicBrandInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.square;

    canvas.drawLine(const Offset(17, 9), const Offset(17, 25), crossPaint);
    canvas.drawLine(const Offset(9, 17), const Offset(25, 17), crossPaint);

    final dotRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(24.5, 24.5, 9, 9),
      Radius.circular((tokens.brandMarkRadius / 3).clamp(2.0, 4.5)),
    );
    final dotFill = Paint()..color = tokens.classicBrandDot;
    final dotStroke = Paint()
      ..color = tokens.classicBrandInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawRRect(dotRRect, dotFill);
    canvas.drawRRect(dotRRect, dotStroke);
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.tokens != tokens;
  }
}
