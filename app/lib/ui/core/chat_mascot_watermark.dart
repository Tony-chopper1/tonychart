import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Custom-drawn vector line-art mascot watermark inspired by the user's
/// reference sketch, anchored subtly at the bottom-right of every chat section.
class ChatMascotWatermark extends StatelessWidget {
  const ChatMascotWatermark({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = TonyColors.of(context).isDark;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 10, bottom: 0),
          child: SizedBox(
            width: 300,
            height: 310,
            child: CustomPaint(
              painter: _MascotLineArtPainter(
                lineColor: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : const Color(0xFF283444).withValues(alpha: 0.12),
                fineColor: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFF283444).withValues(alpha: 0.07),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MascotLineArtPainter extends CustomPainter {
  const _MascotLineArtPainter({
    required this.lineColor,
    required this.fineColor,
  });

  final Color lineColor;
  final Color fineColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Work in a clean 300x310 virtual canvas scaled to fit.
    final sx = size.width / 300.0;
    final sy = size.height / 310.0;
    canvas.save();
    canvas.scale(sx, sy);

    final main = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bold = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fine = Paint()
      ..color = fineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // --- 1. Left & right branching antlers ---
    final leftAntler = Path()
      ..moveTo(74, 134)
      ..cubicTo(52, 132, 34, 118, 36, 98)
      ..cubicTo(38, 86, 48, 86, 51, 98)
      ..cubicTo(48, 72, 52, 48, 64, 48)
      ..cubicTo(74, 48, 74, 72, 70, 96)
      ..cubicTo(74, 78, 82, 56, 90, 62)
      ..cubicTo(96, 68, 88, 98, 82, 122);
    canvas.drawPath(leftAntler, bold);

    final rightAntler = Path()
      ..moveTo(222, 128)
      ..cubicTo(246, 126, 268, 108, 266, 86)
      ..cubicTo(264, 74, 254, 74, 250, 88)
      ..cubicTo(256, 62, 254, 38, 240, 38)
      ..cubicTo(228, 38, 226, 62, 228, 86)
      ..cubicTo(222, 64, 214, 44, 206, 50)
      ..cubicTo(198, 56, 208, 88, 214, 114);
    canvas.drawPath(rightAntler, bold);

    // Small metal ring cuff on right antler base
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(220, 122), width: 16, height: 22),
      main,
    );
    for (final dy in const [-5.0, 0.0, 5.0]) {
      canvas.drawCircle(Offset(218, 122 + dy), 1.6, fine);
    }

    // Small floppy ears under antlers
    final leftEar = Path()
      ..moveTo(86, 152)
      ..quadraticBezierTo(64, 154, 62, 166)
      ..quadraticBezierTo(74, 174, 92, 166);
    canvas.drawPath(leftEar, main);

    final rightEar = Path()
      ..moveTo(214, 146)
      ..quadraticBezierTo(238, 144, 242, 158)
      ..quadraticBezierTo(230, 168, 210, 162);
    canvas.drawPath(rightEar, main);

    // --- 2. Big iconic dome hat ---
    final hatDome = Path()
      ..moveTo(74, 138)
      ..cubicTo(62, 60, 108, 20, 154, 20)
      ..cubicTo(204, 20, 242, 64, 226, 134);
    canvas.drawPath(hatDome, bold);

    // Back hat rim curve behind right side
    final hatBack = Path()
      ..moveTo(218, 158)
      ..quadraticBezierTo(238, 182, 208, 202);
    canvas.drawPath(hatBack, main);

    // Decorative circular studs on hat dome
    const studs = [
      Offset(118, 36),
      Offset(142, 29),
      Offset(168, 31),
      Offset(192, 42),
      Offset(94, 56),
      Offset(84, 78),
      Offset(84, 102),
      Offset(204, 64),
      Offset(210, 88),
      Offset(206, 110),
    ];
    for (final pt in studs) {
      canvas.drawCircle(pt, 5.2, main);
    }

    // Inner circular badge + bold X on front of hat (cleanly above brim)
    canvas.save();
    canvas.translate(148, 74);
    canvas.rotate(-0.10);
    canvas.drawCircle(Offset.zero, 36, main);
    canvas.drawCircle(Offset.zero, 31, fine);

    // Crisp X mark polygon
    const arm = 21.0;
    const w = 7.5;
    final xPath = Path()
      ..moveTo(-w, -arm)
      ..lineTo(0, -w - 2)
      ..lineTo(w, -arm)
      ..lineTo(arm, -w)
      ..lineTo(w + 2, 0)
      ..lineTo(arm, w)
      ..lineTo(w, arm)
      ..lineTo(0, w + 2)
      ..lineTo(-w, arm)
      ..lineTo(-arm, w)
      ..lineTo(-w - 2, 0)
      ..lineTo(-arm, -w)
      ..close();
    canvas.drawPath(xPath, bold);
    canvas.restore();

    // --- 3. Fluffy curved hat brim ---
    final brim = Path()
      ..moveTo(74, 166)
      ..cubicTo(62, 134, 96, 108, 146, 106)
      ..cubicTo(192, 104, 224, 122, 212, 152)
      ..cubicTo(198, 132, 168, 126, 138, 130)
      ..cubicTo(106, 134, 88, 148, 74, 166)
      ..close();
    canvas.drawPath(brim, bold);

    // Subtle fluff hatch lines along brim
    for (var i = 0; i < 14; i++) {
      final t = i / 13.0;
      final bx = 80.0 + t * 124.0;
      final by = 148.0 - math.sin(t * math.pi) * 26.0;
      canvas.drawLine(Offset(bx, by), Offset(bx - 2, by + 9), fine);
    }

    // Left & right hanging ear flaps + buckle on right strap
    final leftFlap = Path()
      ..moveTo(92, 162)
      ..quadraticBezierTo(78, 198, 78, 222)
      ..quadraticBezierTo(82, 232, 90, 224)
      ..quadraticBezierTo(96, 198, 102, 178);
    canvas.drawPath(leftFlap, main);

    final rightFlap = Path()
      ..moveTo(196, 148)
      ..quadraticBezierTo(212, 186, 214, 214)
      ..quadraticBezierTo(208, 226, 198, 220)
      ..quadraticBezierTo(190, 192, 182, 164);
    canvas.drawPath(rightFlap, main);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(196, 206, 18, 16),
        const Radius.circular(3),
      ),
      main,
    );

    // --- 4. Cute face, expressive eyes, nose & open smile ---
    final face = Path()
      ..moveTo(96, 166)
      ..cubicTo(94, 204, 118, 224, 146, 224)
      ..cubicTo(174, 224, 196, 200, 194, 158);
    canvas.drawPath(face, bold);

    // Left & right round eyes
    canvas.drawCircle(const Offset(118, 176), 12.5, bold);
    canvas.drawCircle(const Offset(118, 176), 8.5, main);
    canvas.drawCircle(const Offset(164, 174), 12.5, bold);
    canvas.drawCircle(const Offset(164, 174), 8.5, main);

    // Determined cute angled brows
    canvas.drawLine(const Offset(108, 156), const Offset(128, 164), main);
    canvas.drawLine(const Offset(154, 162), const Offset(174, 154), main);

    // Cute rounded nose
    final nose = Path()
      ..moveTo(135, 186)
      ..quadraticBezierTo(141, 182, 147, 186)
      ..quadraticBezierTo(144, 193, 141, 193)
      ..quadraticBezierTo(138, 193, 135, 186)
      ..close();
    canvas.drawPath(nose, main);

    // Happy open mouth
    final mouth = Path()
      ..moveTo(130, 198)
      ..quadraticBezierTo(136, 196, 141, 192)
      ..quadraticBezierTo(146, 196, 152, 198)
      ..quadraticBezierTo(148, 218, 140, 218)
      ..quadraticBezierTo(132, 218, 130, 198)
      ..close();
    canvas.drawPath(mouth, main);

    // --- 5. Crossed arms, striped torso & little backpack with X ---
    // Crossed left arm over right arm
    final armTop = Path()
      ..moveTo(106, 224)
      ..cubicTo(116, 244, 148, 244, 172, 254)
      ..cubicTo(164, 268, 130, 264, 102, 246);
    canvas.drawPath(armTop, bold);

    final armUnder = Path()
      ..moveTo(182, 222)
      ..cubicTo(168, 242, 134, 256, 106, 268)
      ..quadraticBezierTo(102, 258, 110, 250);
    canvas.drawPath(armUnder, bold);

    // Torso outline
    final torso = Path()
      ..moveTo(108, 248)
      ..quadraticBezierTo(100, 282, 102, 308)
      ..moveTo(182, 244)
      ..quadraticBezierTo(192, 278, 192, 308);
    canvas.drawPath(torso, bold);

    // Subtle vertical stripes on shirt
    for (final sx in const [116.0, 130.0, 144.0, 158.0, 172.0, 182.0]) {
      canvas.drawLine(Offset(sx, 262), Offset(sx + (sx - 146) * 0.08, 308), fine);
    }

    // Little backpack peeking on right side with X emblem
    final pack = Path()
      ..moveTo(192, 224)
      ..quadraticBezierTo(222, 226, 222, 266)
      ..quadraticBezierTo(222, 294, 194, 296);
    canvas.drawPath(pack, bold);

    final packX = Path()
      ..moveTo(202, 256)
      ..lineTo(214, 270)
      ..moveTo(214, 256)
      ..lineTo(202, 270);
    canvas.drawPath(packX, main);

    // Backpack shoulder strap
    canvas.drawLine(const Offset(180, 220), const Offset(194, 260), main);
    canvas.drawLine(const Offset(172, 222), const Offset(186, 264), fine);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MascotLineArtPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.fineColor != fineColor;
}
