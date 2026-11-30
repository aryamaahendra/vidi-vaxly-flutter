import 'package:flutter/material.dart';

import '../../core/theme/app_appearance.dart';
import '../../core/theme/app_visual_tokens.dart';

/// Renders the Vidi-Vaxly clinical cross + dot mark in Soft Care or Classic style.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32, this.variantOverride});

  final double size;
  final UiVariant? variantOverride;

  @override
  Widget build(BuildContext context) {
    final baseTokens = context.visualTokens;
    final activeVariant = variantOverride ?? baseTokens.variant;
    final tokens = activeVariant == baseTokens.variant
        ? baseTokens
        : AppVisualTokens.resolve(
            activeVariant,
            baseTokens.colorTheme,
            classicRadius: baseTokens.classicRadius,
          );

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _BrandMarkPainter(
            tokens: tokens,
            isSoft: activeVariant == UiVariant.soft,
          ),
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.tokens, required this.isSoft});

  final AppVisualTokens tokens;
  final bool isSoft;

  @override
  void paint(Canvas canvas, Size size) {
    // Scale from the 36x36 reference viewBox to the target widget size.
    canvas.save();
    canvas.scale(size.width / 36.0, size.height / 36.0);

    if (isSoft) {
      _paintSoft(canvas);
    } else {
      _paintClassic(canvas);
    }

    canvas.restore();
  }

  void _paintSoft(Canvas canvas) {
    const rect = Rect.fromLTWH(2, 2, 32, 32);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(11));

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tokens.brandFrom, tokens.brandTo],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    final crossPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(const Offset(18, 10.5), const Offset(18, 25.5), crossPaint);
    canvas.drawLine(const Offset(10.5, 18), const Offset(25.5, 18), crossPaint);

    final dotFill = Paint()..color = tokens.brandDot;
    final dotStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawCircle(const Offset(28, 28), 5, dotFill);
    canvas.drawCircle(const Offset(28, 28), 5, dotStroke);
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
    return oldDelegate.isSoft != isSoft || oldDelegate.tokens != tokens;
  }
}
