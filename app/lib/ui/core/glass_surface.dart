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
      drawOrb(const Alignment(-0.85, -0.8), 0.75, const Color(0xFF5067C9), 0.50);
      drawOrb(const Alignment(0.15, -0.65), 0.65, const Color(0xFF1D7FA8), 0.42);
      drawOrb(const Alignment(-0.55, 0.85), 0.72, const Color(0xFF238F86), 0.36);
      drawOrb(const Alignment(0.75, 0.72), 0.78, const Color(0xFF9C546E), 0.40);
      drawOrb(const Alignment(0.88, -0.25), 0.52, const Color(0xFF6B53C2), 0.32);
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
    this.blurSigma = 24,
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
            color: c.panelShadow,
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: br,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c.isDark
                    ? [
                        c.panelBg.withValues(alpha: 0.62),
                        c.panelBg.withValues(alpha: 0.44),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.68),
                        Colors.white.withValues(alpha: 0.40),
                      ],
              ),
              border: Border.all(
                color: c.panelBorder,
                width: 1.4,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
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
                  Colors.white.withValues(alpha: 0.03),
                  Colors.transparent,
                  const Color(0xFF1E293B).withValues(alpha: 0.16),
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
    final start = widget.tintStart ?? c.selectedStart.withValues(alpha: 0.72);
    final end = widget.tintEnd ?? c.selectedEnd.withValues(alpha: 0.86);

    final bubble = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : (_hovered ? 1.05 : 1.0),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutBack,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: br,
              boxShadow: [
                BoxShadow(
                  color: end.withValues(alpha: _hovered ? 0.42 : 0.28),
                  blurRadius: _hovered ? 18 : 13,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.45),
                  blurRadius: 6,
                  offset: const Offset(0, -1),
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
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Tinted translucent liquid core
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: br,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [start, end],
                          ),
                          border: Border.all(
                            color: widget.borderColor ??
                                Colors.white.withValues(alpha: 0.62),
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    // Top curved specular droplet meniscus reflection
                    Positioned(
                      top: 2.5,
                      left: widget.radius * 0.26,
                      right: widget.radius * 0.26,
                      height: (widget.height ?? 34) * 0.36,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.62),
                                Colors.white.withValues(alpha: 0.04),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Bottom subtle inner bounce glow
                    Positioned(
                      bottom: 2,
                      left: widget.radius * 0.34,
                      right: widget.radius * 0.34,
                      height: 4.5,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                      ),
                    ),
                    // Crisp unblurred foreground icon / label
                    Padding(
                      padding: widget.padding ?? EdgeInsets.zero,
                      child: widget.child,
                    ),
                  ],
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
