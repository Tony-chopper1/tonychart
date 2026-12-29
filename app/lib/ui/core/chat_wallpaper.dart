import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Subtle Telegram-inspired geometric doodle/dot wallpaper painted offline.
class ChatWallpaper extends StatelessWidget {
  const ChatWallpaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return CustomPaint(
      painter: _WallpaperPainter(
        background: c.canvas,
        tint: c.wallpaperTint,
      ),
      child: child,
    );
  }
}

class _WallpaperPainter extends CustomPainter {
  const _WallpaperPainter({required this.background, required this.tint});

  final Color background;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    final dotPaint = Paint()
      ..color = tint.withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = tint.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    const step = 64.0;
    final cols = (size.width / step).ceil() + 1;
    final rows = (size.height / step).ceil() + 1;

    for (var r = 0; r < rows; r++) {
      for (var col = 0; col < cols; col++) {
        final offsetX = (r.isOdd ? step * 0.5 : 0.0) + col * step;
        final offsetY = r * step;
        final hash = (r * 31 + col * 17) % 5;

        switch (hash) {
          case 0:
            // Tiny lock/shield diamond motif
            final path = Path()
              ..moveTo(offsetX, offsetY - 7)
              ..lineTo(offsetX + 6, offsetY)
              ..lineTo(offsetX, offsetY + 7)
              ..lineTo(offsetX - 6, offsetY)
              ..close();
            canvas.drawPath(path, strokePaint);
          case 1:
            // Paper-plane chevron motif
            final path = Path()
              ..moveTo(offsetX - 7, offsetY + 2)
              ..lineTo(offsetX + 7, offsetY - 5)
              ..lineTo(offsetX + 2, offsetY + 6)
              ..lineTo(offsetX - 1, offsetY + 1)
              ..close();
            canvas.drawPath(path, strokePaint);
          case 2:
            canvas.drawCircle(Offset(offsetX, offsetY), 4.5, strokePaint);
          case 3:
            canvas.save();
            canvas.translate(offsetX, offsetY);
            canvas.rotate(math.pi / 4);
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(-4, -4, 8, 8),
                const Radius.circular(2),
              ),
              strokePaint,
            );
            canvas.restore();
          default:
            canvas.drawCircle(Offset(offsetX, offsetY), 1.8, dotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WallpaperPainter oldDelegate) =>
      oldDelegate.background != background || oldDelegate.tint != tint;
}
