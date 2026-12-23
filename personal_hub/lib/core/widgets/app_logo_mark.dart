import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Simple flat geometric app mark: rounded square badge with a bold check mark
/// whose tail rises into three vertical bars (habits, money, progress).
/// Uses only two flat colors, zero gradients, and zero purple.
class AppLogoMark extends StatelessWidget {
  const AppLogoMark({
    super.key,
    this.size = 40,
    this.backgroundColor,
    this.foregroundColor,
  });

  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.darkSurface;
    final fg = foregroundColor ?? AppColors.darkAccent;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LogoMarkPainter(background: bg, foreground: fg),
      ),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  _LogoMarkPainter({required this.background, required this.foreground});

  final Color background;
  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final badgePaint = Paint()..color = background;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(rrect, badgePaint);

    final fgPaint = Paint()..color = foreground;
    final barW = w * 0.12;
    final barR = Radius.circular(w * 0.03);

    // Three vertical bars (progress)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.44, h * 0.46, barW, h * 0.30),
        barR,
      ),
      fgPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.60, h * 0.33, barW, h * 0.43),
        barR,
      ),
      fgPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.76, h * 0.20, barW, h * 0.56),
        barR,
      ),
      fgPaint,
    );

    // Bold check mark whose tail connects upward toward the bars
    final checkPaint = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.115
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;

    final path = Path()
      ..moveTo(w * 0.17, h * 0.55)
      ..lineTo(w * 0.30, h * 0.69)
      ..lineTo(w * 0.50, h * 0.46);
    canvas.drawPath(path, checkPaint);
  }

  @override
  bool shouldRepaint(_LogoMarkPainter old) =>
      old.background != background || old.foreground != foreground;
}
