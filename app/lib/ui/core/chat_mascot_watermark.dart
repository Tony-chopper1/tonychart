import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Crisp transparent line-art mascot watermark anchored cleanly at the
/// bottom-right corner of every chat section (white lines in dark, charcoal in light).
class ChatMascotWatermark extends StatelessWidget {
  const ChatMascotWatermark({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = TonyColors.of(context).isDark;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Opacity(
            opacity: isDark ? 0.22 : 0.16,
            child: Image.asset(
              isDark ? 'assets/mascot_dark.png' : 'assets/mascot_light.png',
              width: 260,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }
}
