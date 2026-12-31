import 'package:material_ui/material_ui.dart';

import '../widgets/laneless_logo.dart';

/// Welcome screen introducing Laneless, its mission around safer lane
/// discipline, and a clear entry action to get started.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
  });

  final VoidCallback onGetStarted;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  bool _hasStartedAnimation = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStartedAnimation) return;
    _hasStartedAnimation = true;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _LaneBackdropPainter(
                  primaryColor: colors.primary,
                  lineColor: colors.onSurface.withValues(
                    alpha: isDark ? 0.08 : 0.06,
                  ),
                  glowAlpha: isDark ? 0.18 : 0.10,
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 40)
                          .clamp(0.0, double.infinity),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Top subtle category badge.
                                Align(
                                  alignment: Alignment.center,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.primary.withValues(
                                        alpha: isDark ? 0.14 : 0.10,
                                      ),
                                      borderRadius: BorderRadius.circular(100),
                                      border: Border.all(
                                        color: colors.primary.withValues(
                                          alpha: isDark ? 0.30 : 0.22,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.shield_outlined,
                                          size: 14,
                                          color: colors.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'AUTOMOBILE SAFETY ASSISTANT',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colors.primary,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 36),

                                // Centered logo area, app name, and tagline.
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: colors.surfaceContainerHighest
                                            .withValues(
                                          alpha: isDark ? 0.32 : 0.55,
                                        ),
                                        border: Border.all(
                                          color: colors.outlineVariant
                                              .withValues(
                                            alpha: isDark ? 0.35 : 0.55,
                                          ),
                                        ),
                                      ),
                                      child: const LanelessLogo(size: 98),
                                    ),
                                    const SizedBox(height: 28),
                                    Text(
                                      'Laneless',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.displaySmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.8,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Smart guidance for safer lane discipline\nand calm, focused driving.',
                                      textAlign: TextAlign.center,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                        height: 1.45,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    const Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        _SafetyPill(
                                          icon: Icons.compare_arrows_rounded,
                                          label: 'Lane Drift Alerts',
                                        ),
                                        _SafetyPill(
                                          icon: Icons.visibility_outlined,
                                          label: 'Road Awareness',
                                        ),
                                        _SafetyPill(
                                          icon: Icons.verified_user_outlined,
                                          label: 'Calm Focus',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 44),

                                // Bottom clear call-to-action area.
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      height: 56,
                                      child: FilledButton(
                                        onPressed: widget.onGetStarted,
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Get Started',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                            SizedBox(width: 10),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Built to encourage safer roads on every trip.',
                                      textAlign: TextAlign.center,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant
                                            .withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyPill extends StatelessWidget {
  const _SafetyPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(
          alpha: isDark ? 0.72 : 0.90,
        ),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LaneBackdropPainter extends CustomPainter {
  const _LaneBackdropPainter({
    required this.primaryColor,
    required this.lineColor,
    required this.glowAlpha,
  });

  final Color primaryColor;
  final Color lineColor;
  final double glowAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft radial ambient glow behind the hero emblem.
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.30),
        radius: 0.75,
        colors: [
          primaryColor.withValues(alpha: glowAlpha),
          primaryColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glowPaint);

    // Subtle perspective road lines receding toward the upper center.
    final lanePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          lineColor,
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.25, w, h * 0.75));

    final leftOuter = Path()
      ..moveTo(w * 0.02, h)
      ..lineTo(w * 0.36, h * 0.28);
    final rightOuter = Path()
      ..moveTo(w * 0.98, h)
      ..lineTo(w * 0.64, h * 0.28);
    final leftInner = Path()
      ..moveTo(w * 0.26, h)
      ..lineTo(w * 0.44, h * 0.28);
    final rightInner = Path()
      ..moveTo(w * 0.74, h)
      ..lineTo(w * 0.56, h * 0.28);

    canvas.drawPath(leftOuter, lanePaint);
    canvas.drawPath(rightOuter, lanePaint);
    canvas.drawPath(leftInner, lanePaint);
    canvas.drawPath(rightInner, lanePaint);

    // Subtle center dashed road line.
    final dashPaint = Paint()
      ..color = primaryColor.withValues(alpha: glowAlpha * 0.7)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const segments = 6;
    for (var i = 0; i < segments; i++) {
      final tStart = i / segments;
      final tEnd = tStart + 0.08;
      final y1 = h * (0.94 - tStart * 0.36);
      final y2 = h * (0.94 - tEnd * 0.36);
      canvas.drawLine(Offset(w * 0.5, y1), Offset(w * 0.5, y2), dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LaneBackdropPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.glowAlpha != glowAlpha;
}
