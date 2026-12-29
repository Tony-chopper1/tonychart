import 'package:flutter/material.dart';

/// Soft Telegram-style gradient avatar with crisp online indicator dot.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    required this.color,
    this.radius = 22,
    this.isOnline = false,
    this.isBot = false,
    this.isGroup = false,
    this.onlineBorderColor,
  });

  final String name;
  final Color color;
  final double radius;
  final bool isOnline;
  final bool isBot;
  final bool isGroup;
  final Color? onlineBorderColor;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(color);
    final lighter =
        hsl.withLightness((hsl.lightness + 0.14).clamp(0.0, 0.92)).toColor();

    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [lighter, color],
              ),
            ),
            alignment: Alignment.center,
            child: isBot
                ? Icon(
                    Icons.smart_toy_rounded,
                    color: Colors.white,
                    size: radius * 0.98,
                  )
                : isGroup
                    ? Icon(
                        Icons.group_rounded,
                        color: Colors.white,
                        size: radius * 1.0,
                      )
                    : Text(
                        _initials,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: radius * 0.72,
                          letterSpacing: 0.2,
                        ),
                      ),
          ),
          if (isOnline && !isBot && !isGroup)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: radius * 0.54,
                height: radius * 0.54,
                decoration: BoxDecoration(
                  color: const Color(0xFF4DCD5E),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: onlineBorderColor ??
                        Theme.of(context).colorScheme.surface,
                    width: 2.2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Telegram-style colored rounded-square leading icon for settings & drawer rows.
class SettingIconBadge extends StatelessWidget {
  const SettingIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 30,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: size * 0.58),
    );
  }
}

/// Compact 8x8 color identicon representing an E2EE safety fingerprint visually.
class SafetyIdenticon extends StatelessWidget {
  const SafetyIdenticon({super.key, required this.fingerprint, this.size = 56});

  final String fingerprint;
  final double size;

  @override
  Widget build(BuildContext context) {
    final seed = fingerprint.codeUnits.fold<int>(7, (a, b) => a * 31 + b);
    const palette = [
      Color(0xFF2B5278),
      Color(0xFF5EB5F7),
      Color(0xFF4DCD5E),
      Color(0xFF8C7AE6),
      Color(0xFF17212B),
      Color(0xFF26A69A),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
          ),
          itemCount: 16,
          itemBuilder: (_, index) {
            final col = index % 4;
            final row = index ~/ 4;
            final mirrored = col > 1 ? 3 - col : col;
            final idx = (seed + row * 7 + mirrored * 13) % palette.length;
            return ColoredBox(color: palette[idx.abs()]);
          },
        ),
      ),
    );
  }
}
