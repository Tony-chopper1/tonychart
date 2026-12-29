import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Atmospheric lavender-blue → icy cyan → warm peach gradient behind floating glass panels.
class LiquidBackdrop extends StatelessWidget {
  const LiquidBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.52, 1.0],
          colors: [c.backdropA, c.backdropB, c.backdropC],
        ),
      ),
      child: child,
    );
  }
}

/// Detached rounded frosted liquid-glass floating panel card.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.panelBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.panelBorder, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: c.panelShadow,
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Soft radial pastel mesh glow rendered inside the active conversation card.
class ChatMeshCanvas extends StatelessWidget {
  const ChatMeshCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return CustomPaint(
      painter: _MeshPainter(
        top: c.meshTop,
        peach: c.meshPeach,
        mint: c.meshMint,
      ),
      child: child,
    );
  }
}

class _MeshPainter extends CustomPainter {
  const _MeshPainter({
    required this.top,
    required this.peach,
    required this.mint,
  });

  final Color top;
  final Color peach;
  final Color mint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = top);

    // Subtle soft mint glow at top-left/mid (fade to 0-alpha mint, NOT black!)
    final mintPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.75, -0.55),
        radius: 0.95,
        colors: [
          mint.withValues(alpha: 0.9),
          mint.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, mintPaint);

    // Soft warm peach glow at bottom-center behind composer
    final peachPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.15, 0.95),
        radius: 0.9,
        colors: [
          peach.withValues(alpha: 0.92),
          peach.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, peachPaint);
  }

  @override
  bool shouldRepaint(covariant _MeshPainter oldDelegate) =>
      oldDelegate.top != top ||
      oldDelegate.peach != peach ||
      oldDelegate.mint != mint;
}
