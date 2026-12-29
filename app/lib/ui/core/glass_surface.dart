import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/chat_mascot_watermark.dart';

/// Atmospheric backdrop:
/// - Dark mode: UNTOUCHED pure OLED black with smoky-silver mist orbs.
/// - Light mode: eye-friendly muted sea-mist + gentle animated liquid water ripples.
class LiquidBackdrop extends StatefulWidget {
  const LiquidBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<LiquidBackdrop> createState() => _LiquidBackdropState();
}

class _LiquidBackdropState extends State<LiquidBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _OrbBackdropPainter(
            isDark: c.isDark,
            baseA: c.backdropA,
            baseB: c.backdropB,
            baseC: c.backdropC,
            phase: _controller.value * 2 * math.pi,
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _OrbBackdropPainter extends CustomPainter {
  const _OrbBackdropPainter({
    required this.isDark,
    required this.baseA,
    required this.baseB,
    required this.baseC,
    required this.phase,
  });

  final bool isDark;
  final Color baseA;
  final Color baseB;
  final Color baseC;
  final double phase;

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
      // Deep OLED black base with slow drifting jewel-tone matte color shades
      // (subtle enough to stay sleek dark glass, rich enough never to feel flat)
      final dx1 = math.sin(phase) * 0.18;
      final dy1 = math.cos(phase * 0.85) * 0.14;
      final dx2 = math.cos(phase * 0.75) * 0.20;
      final dy2 = math.sin(phase * 0.9) * 0.15;

      drawOrb(Alignment(-0.82 + dx1, -0.76 + dy1), 0.76, const Color(0xFF1D3E6E), 0.42); // deep sapphire
      drawOrb(Alignment(0.18 - dx2, -0.68 - dy1), 0.68, const Color(0xFF164A52), 0.34); // dark ocean teal
      drawOrb(Alignment(-0.52 - dx2, 0.82 + dy2), 0.72, const Color(0xFF3E225C), 0.38); // dusky plum-violet
      drawOrb(Alignment(0.76 + dx1, 0.72 - dy2), 0.78, const Color(0xFF5A2A3B), 0.34); // muted rose-umber
      drawOrb(Alignment(0.86 - dx1, -0.18 + dy2), 0.56, const Color(0xFF283566), 0.30); // smoky indigo
    } else {
      // Calm, eye-friendly muted water pools drifting gently behind crystal glass
      final dx1 = math.sin(phase) * 0.14;
      final dy1 = math.cos(phase * 0.8) * 0.10;
      final dx2 = math.cos(phase * 0.9) * 0.16;
      final dy2 = math.sin(phase * 0.7) * 0.12;

      drawOrb(Alignment(-0.78 + dx1, -0.72 + dy1), 0.85, const Color(0xFF7DA3C4), 0.55);
      drawOrb(Alignment(0.15 + dx2, -0.58 - dy1), 0.75, const Color(0xFF78B4C4), 0.48);
      drawOrb(Alignment(-0.55 - dx2, 0.78 + dy2), 0.80, const Color(0xFF7FB8A6), 0.46);
      drawOrb(Alignment(0.72 + dx1, 0.74 - dy2), 0.82, const Color(0xFFD6B3A4), 0.44);
      drawOrb(Alignment(0.88 - dx1, -0.18 + dy1), 0.62, const Color(0xFF9EA8CE), 0.42);

      // Gentle translucent water-wave bands & soft caustic ripple rings
      for (var w = 0; w < 3; w++) {
        final wavePath = Path();
        final baseY = size.height * (0.28 + w * 0.25);
        final amp = 22.0 + w * 6;
        wavePath.moveTo(0, size.height);
        for (double x = 0; x <= size.width; x += 28) {
          final y = baseY +
              math.sin((x / size.width) * 2 * math.pi + phase + w * 1.6) * amp +
              math.cos((x / size.width) * 3 * math.pi - phase * 0.8 + w) * 8;
          wavePath.lineTo(x, y);
        }
        wavePath.lineTo(size.width, size.height);
        wavePath.close();
        canvas.drawPath(
          wavePath,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.085 - w * 0.018),
        );
      }

      // Soft expanding water ripple rings
      final ripplePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      for (var i = 0; i < 3; i++) {
        final t = ((phase / (2 * math.pi)) + i / 3.0) % 1.0;
        final cx = size.width * (0.25 + i * 0.27);
        final cy = size.height * (0.35 + (i.isOdd ? 0.28 : 0.02));
        final radius = 30.0 + t * (size.shortestSide * 0.45);
        ripplePaint.color = Colors.white.withValues(alpha: (1.0 - t) * 0.22);
        canvas.drawCircle(Offset(cx, cy), radius, ripplePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OrbBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.baseA != baseA ||
      oldDelegate.baseB != baseB ||
      oldDelegate.baseC != baseC ||
      oldDelegate.phase != phase;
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
          filter: ImageFilter.blur(
            sigmaX: c.isDark ? blurSigma : 20,
            sigmaY: c.isDark ? blurSigma : 20,
          ),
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
                              const Color(0xFFEDF4F8).withValues(alpha: 0.34),
                              const Color(0xFFE3EEF4).withValues(alpha: 0.16),
                            ],
                    ),
                    border: Border.all(
                      color: c.isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.white.withValues(alpha: 0.36),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
              // Matte bead-blasted grain ONLY on Dark Mode; Light Mode is crystal-clear liquid water glass
              if (c.isDark)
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
      child: ClipRect(
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(child: _ChatTopWave()),
            ),
            const Positioned.fill(child: ChatMascotWatermark()),
            child,
          ],
        ),
      ),
    );
  }
}

/// Layered translucent liquid-glass wave ribbons draped along the top edge
/// of the message section block.
class _ChatTopWave extends StatefulWidget {
  const _ChatTopWave();

  @override
  State<_ChatTopWave> createState() => _ChatTopWaveState();
}

class _ChatTopWaveState extends State<_ChatTopWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = TonyColors.of(context).isDark;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ChatTopWavePainter(
            isDark: isDark,
            phase: _controller.value * 2 * math.pi,
          ),
        );
      },
    );
  }
}

class _ChatTopWavePainter extends CustomPainter {
  const _ChatTopWavePainter({
    required this.isDark,
    required this.phase,
  });

  final bool isDark;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final maxBand = (size.height * 0.25).clamp(112.0, 174.0);

    final layers = isDark
        ? const [
            _WaveLayerSpec(
              depthFactor: 1.0,
              amp1: 28.0,
              amp2: 11.0,
              freq1: 2.2,
              freq2: 3.6,
              speed: 1.0,
              phaseOffset: 0.9,
              topColor: Color(0x5228559A), // deep sapphire ~0.32
              bottomColor: Color(0x141B3B6E), // ~0.08
              rimAlpha: 0.14,
              rimWidth: 1.05,
            ),
            _WaveLayerSpec(
              depthFactor: 0.72,
              amp1: 24.0,
              amp2: 9.0,
              freq1: 2.5,
              freq2: 4.0,
              speed: -0.9,
              phaseOffset: 2.6,
              topColor: Color(0x451F6A78), // ocean teal ~0.27
              bottomColor: Color(0x10154A54), // ~0.06
              rimAlpha: 0.17,
              rimWidth: 1.15,
            ),
            _WaveLayerSpec(
              depthFactor: 0.45,
              amp1: 18.0,
              amp2: 7.5,
              freq1: 2.0,
              freq2: 3.2,
              speed: 0.75,
              phaseOffset: 4.7,
              topColor: Color(0x308EB8F0), // smoky frost blue-white ~0.19
              bottomColor: Color(0x0AA8C7F0), // ~0.04
              rimAlpha: 0.20,
              rimWidth: 1.15,
            ),
          ]
        : const [
            _WaveLayerSpec(
              depthFactor: 1.0,
              amp1: 28.0,
              amp2: 11.0,
              freq1: 2.2,
              freq2: 3.6,
              speed: 1.0,
              phaseOffset: 0.9,
              topColor: Color(0x4A6FA0C8), // slate sea-mist ~0.29
              bottomColor: Color(0x146FA0C8), // ~0.08
              rimAlpha: 0.44,
              rimWidth: 1.15,
            ),
            _WaveLayerSpec(
              depthFactor: 0.72,
              amp1: 24.0,
              amp2: 9.0,
              freq1: 2.5,
              freq2: 4.0,
              speed: -0.9,
              phaseOffset: 2.6,
              topColor: Color(0x407BC0B8), // soft aqua-sage ~0.25
              bottomColor: Color(0x127BC0B8), // ~0.07
              rimAlpha: 0.54,
              rimWidth: 1.25,
            ),
            _WaveLayerSpec(
              depthFactor: 0.45,
              amp1: 18.0,
              amp2: 7.5,
              freq1: 2.0,
              freq2: 3.2,
              speed: 0.75,
              phaseOffset: 4.7,
              topColor: Color(0x75FFFFFF), // crystal white ~0.46
              bottomColor: Color(0x1CFFFFFF), // ~0.11
              rimAlpha: 0.68,
              rimWidth: 1.3,
            ),
          ];

    for (final layer in layers) {
      final baseY = maxBand * layer.depthFactor * 0.78;
      final fillPath = Path()..moveTo(0, 0);
      final crestPath = Path();

      final steps = (size.width / 8.0).ceil().clamp(24, 240);
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = t * size.width;
        final y = baseY +
            math.sin(t * layer.freq1 * math.pi + phase * layer.speed + layer.phaseOffset) *
                layer.amp1 +
            math.cos(t * layer.freq2 * math.pi - phase * layer.speed * 0.7 + layer.phaseOffset * 1.3) *
                layer.amp2;
        fillPath.lineTo(x, y);
        if (i == 0) {
          crestPath.moveTo(x, y);
        } else {
          crestPath.lineTo(x, y);
        }
      }

      fillPath
        ..lineTo(size.width, 0)
        ..close();

      final gradRect = Rect.fromLTWH(0, 0, size.width, maxBand + 28);
      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [layer.topColor, layer.bottomColor],
          ).createShader(gradRect),
      );

      canvas.drawPath(
        crestPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = layer.rimWidth
          ..color = Colors.white.withValues(alpha: layer.rimAlpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChatTopWavePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.phase != phase;
}

class _WaveLayerSpec {
  const _WaveLayerSpec({
    required this.depthFactor,
    required this.amp1,
    required this.amp2,
    required this.freq1,
    required this.freq2,
    required this.speed,
    required this.phaseOffset,
    required this.topColor,
    required this.bottomColor,
    required this.rimAlpha,
    required this.rimWidth,
  });

  final double depthFactor;
  final double amp1;
  final double amp2;
  final double freq1;
  final double freq2;
  final double speed;
  final double phaseOffset;
  final Color topColor;
  final Color bottomColor;
  final double rimAlpha;
  final double rimWidth;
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
