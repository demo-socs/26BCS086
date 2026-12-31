import 'package:material_ui/material_ui.dart';

/// Geometric logo mark for Laneless featuring converging lane lines,
/// a centered dashed divider, and a forward guidance chevron.
class LanelessLogo extends StatelessWidget {
  const LanelessLogo({
    super.key,
    this.size = 96,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(size * 0.28);

    return Semantics(
      image: true,
      label: 'Laneless logo',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF15253B), Color(0xFF0A1320)]
                : const [Color(0xFF0F2537), Color(0xFF16384C)],
          ),
          border: Border.all(
            color: colors.primary.withValues(alpha: isDark ? 0.45 : 0.35),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.primary.withValues(alpha: isDark ? 0.28 : 0.20),
              blurRadius: size * 0.32,
              offset: Offset(0, size * 0.12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
              blurRadius: size * 0.18,
              offset: Offset(0, size * 0.06),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: CustomPaint(
            size: Size.square(size),
            painter: _LanelessLogoPainter(
              accentColor: const Color(0xFF2DD4BF),
              laneColor: Colors.white,
              signalColor: const Color(0xFFFBBF24),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanelessLogoPainter extends CustomPainter {
  const _LanelessLogoPainter({
    required this.accentColor,
    required this.laneColor,
    required this.signalColor,
  });

  final Color accentColor;
  final Color laneColor;
  final Color signalColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle top ambient glow behind the guidance chevron.
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 0.7,
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glowPaint);

    // Outer converging lane lines.
    final outerLanePaint = Paint()
      ..color = laneColor.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final leftLane = Path()
      ..moveTo(w * 0.21, h * 0.80)
      ..quadraticBezierTo(w * 0.30, h * 0.56, w * 0.39, h * 0.38);

    final rightLane = Path()
      ..moveTo(w * 0.79, h * 0.80)
      ..quadraticBezierTo(w * 0.70, h * 0.56, w * 0.61, h * 0.38);

    canvas.drawPath(leftLane, outerLanePaint);
    canvas.drawPath(rightLane, outerLanePaint);

    // Center dashed lane guide in primary teal accent.
    final dashPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.50, h * 0.80),
      Offset(w * 0.50, h * 0.66),
      dashPaint,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.56),
      Offset(w * 0.50, h * 0.45),
      dashPaint..strokeWidth = w * 0.045,
    );

    // Forward safety chevron indicating clear lane alignment ahead.
    final chevronPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final chevron = Path()
      ..moveTo(w * 0.36, h * 0.31)
      ..lineTo(w * 0.50, h * 0.19)
      ..lineTo(w * 0.64, h * 0.31);

    canvas.drawPath(chevron, chevronPaint);

    // Small amber beacon dot signaling active lane assistance.
    final beaconPaint = Paint()..color = signalColor;
    canvas.drawCircle(Offset(w * 0.50, h * 0.34), w * 0.042, beaconPaint);
  }

  @override
  bool shouldRepaint(covariant _LanelessLogoPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.laneColor != laneColor ||
      oldDelegate.signalColor != signalColor;
}
