import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Vivid layered atmospheric orbs behind frosted glass so refraction shines through.
class LiquidBackdrop extends StatelessWidget {
  const LiquidBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return CustomPaint(
      painter: _OrbBackdropPainter(
        isDark: c.isDark,
        baseA: c.backdropA,
        baseB: c.backdropB,
        baseC: c.backdropC,
      ),
      child: child,
    );
  }
}

class _OrbBackdropPainter extends CustomPainter {
  const _OrbBackdropPainter({
    required this.isDark,
    required this.baseA,
    required this.baseB,
    required this.baseC,
  });

  final bool isDark;
  final Color baseA;
  final Color baseB;
  final Color baseC;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.5, 1.0],
          colors: [baseA, baseB, baseC],
        ).createShader(rect),
    );

    void drawOrb(Alignment center, double radius, Color color, double alpha) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: center,
            radius: radius,
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );
    }

    if (isDark) {
      // Pure OLED black base with soft luminous smoky-silver mist orbs
      // so the transparent frosted blur effect visibly glows through panels
      drawOrb(const Alignment(-0.82, -0.78), 0.72, const Color(0xFF3E424D), 0.42);
      drawOrb(const Alignment(0.12, -0.68), 0.62, const Color(0xFF2D313A), 0.34);
      drawOrb(const Alignment(-0.48, 0.86), 0.68, const Color(0xFF353842), 0.32);
      drawOrb(const Alignment(0.76, 0.72), 0.72, const Color(0xFF454854), 0.36);
      drawOrb(const Alignment(0.88, -0.22), 0.50, const Color(0xFF333640), 0.30);
    } else {
      drawOrb(const Alignment(-0.88, -0.82), 0.82, const Color(0xFF9BA8F8), 0.72);
      drawOrb(const Alignment(0.05, -0.68), 0.70, const Color(0xFF8FD3F4), 0.62);
      drawOrb(const Alignment(-0.62, 0.82), 0.75, const Color(0xFF8EE5C9), 0.55);
      drawOrb(const Alignment(0.72, 0.78), 0.82, const Color(0xFFFFBFA4), 0.72);
      drawOrb(const Alignment(0.92, -0.22), 0.58, const Color(0xFFD7B7FF), 0.55);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.baseA != baseA ||
      oldDelegate.baseB != baseB ||
      oldDelegate.baseC != baseC;
}

/// Detached rounded liquid-glass panel with real BackdropFilter blur,
/// specular diagonal sheen, and luminous rim border.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.blurSigma = 30,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final br = BorderRadius.circular(radius);

    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: c.panelShadow.withValues(alpha: c.isDark ? 0.34 : 0.14),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: br,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: c.isDark
                          ? [
                              Colors.white.withValues(alpha: 0.08),
                              c.panelBg.withValues(alpha: 0.26),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.44),
                              Colors.white.withValues(alpha: 0.24),
                            ],
                    ),
                    border: Border.all(
                      color: c.isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.white.withValues(alpha: 0.48),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(child: _MatteGrainOverlay()),
              ),
              Padding(
                padding: padding ?? EdgeInsets.zero,
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ultra-subtle bead-blasted matte grain texture (zero image asset needed).
class _MatteGrainOverlay extends StatelessWidget {
  const _MatteGrainOverlay();

  @override
  Widget build(BuildContext context) {
    final isDark = TonyColors.of(context).isDark;
    return CustomPaint(painter: _MatteGrainPainter(isDark: isDark));
  }
}

class _MatteGrainPainter extends CustomPainter {
  const _MatteGrainPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final lightDot = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.032 : 0.075);
    final darkDot = Paint()
      ..color = Colors.black.withValues(alpha: isDark ? 0.05 : 0.018);

    const step = 7.0;
    final cols = (size.width / step).ceil();
    final rows = (size.height / step).ceil();
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        // Fast deterministic hash for fine matte frosted scatter
        final h = (x * 374761393 + y * 668265263) ^ ((x + y) * 1274126177);
        if ((h & 3) == 0) {
          final dx = ((h >> 4) & 3) * 1.4;
          final dy = ((h >> 6) & 3) * 1.4;
          canvas.drawRect(
            Rect.fromLTWH(x * step + dx, y * step + dy, 1.3, 1.3),
            ((h >> 2) & 1) == 0 ? lightDot : darkDot,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MatteGrainPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

/// Subtle translucent glass sheen inside the active conversation card
/// allowing the rich atmospheric orbs behind the panel to glow softly through.
class ChatMeshCanvas extends StatelessWidget {
  const ChatMeshCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: c.isDark
              ? [
                  Colors.white.withValues(alpha: 0.02),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.25),
                ]
              : [
                  Colors.white.withValues(alpha: 0.24),
                  Colors.white.withValues(alpha: 0.06),
                  Colors.white.withValues(alpha: 0.22),
                ],
        ),
      ),
      child: child,
    );
  }
}

/// Plump bubbly liquid-morphism button with BackdropFilter blur, curved top
/// specular meniscus highlight, bottom rim bounce, and springy press squish.
class LiquidBubbleButton extends StatefulWidget {
  const LiquidBubbleButton({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 22,
    this.padding,
    this.width,
    this.height,
    this.tintStart,
    this.tintEnd,
    this.borderColor,
    this.blurSigma = 18,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final Color? tintStart;
  final Color? tintEnd;
  final Color? borderColor;
  final double blurSigma;
  final String? tooltip;

  @override
  State<LiquidBubbleButton> createState() => _LiquidBubbleButtonState();
}

class _LiquidBubbleButtonState extends State<LiquidBubbleButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final br = BorderRadius.circular(widget.radius);
    final start = widget.tintStart ?? c.selectedStart.withValues(alpha: 0.62);
    final end = widget.tintEnd ?? c.selectedEnd.withValues(alpha: 0.80);

    final bubble = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : (_hovered ? 1.04 : 1.0),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: br,
              boxShadow: [
                BoxShadow(
                  color: end.withValues(alpha: _hovered ? 0.34 : 0.22),
                  blurRadius: _hovered ? 18 : 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: br,
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: widget.blurSigma,
                  sigmaY: widget.blurSigma,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: br,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [start, end],
                    ),
                    border: widget.borderColor != null
                        ? Border.all(color: widget.borderColor!, width: 1.0)
                        : null,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: br,
                      // Seamless soft liquid radial sheen — no boxy overlay strip
                      gradient: RadialGradient(
                        center: const Alignment(-0.55, -0.85),
                        radius: 1.25,
                        colors: [
                          Colors.white.withValues(alpha: _hovered ? 0.30 : 0.20),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    child: Center(
                      widthFactor: widget.width == null ? 1.0 : null,
                      heightFactor: widget.height == null ? 1.0 : null,
                      child: Padding(
                        padding: widget.padding ?? EdgeInsets.zero,
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: bubble);
    }
    return bubble;
  }
}
