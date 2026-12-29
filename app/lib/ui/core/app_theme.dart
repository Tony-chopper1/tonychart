import 'package:flutter/material.dart';

/// Semantic colors inspired by modern Telegram light and dark themes.
abstract final class AppPalette {
  // Brand & accents
  static const Color primary = Color(0xFF2AABEE);
  static const Color primaryDark = Color(0xFF229ED9);
  static const Color encrypted = Color(0xFF2ECC71);
  static const Color warning = Color(0xFFF5A623);
  static const Color danger = Color(0xFFE5484D);
  static const Color stealth = Color(0xFF8E7CFF);

  // Dark theme surfaces
  static const Color darkBg = Color(0xFF0E1621);
  static const Color darkSurface = Color(0xFF17212B);
  static const Color darkSurfaceAlt = Color(0xFF1E2C3A);
  static const Color darkRail = Color(0xFF101923);
  static const Color darkDivider = Color(0xFF23303E);
  static const Color darkIncoming = Color(0xFF182533);
  static const Color darkOutgoing = Color(0xFF2B5278);

  // Light theme surfaces
  static const Color lightBg = Color(0xFFEAF1F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF4F7FA);
  static const Color lightRail = Color(0xFFE3ECF3);
  static const Color lightDivider = Color(0xFFDCE4EC);
  static const Color lightIncoming = Color(0xFFFFFFFF);
  static const Color lightOutgoing = Color(0xFFEEFFDE);
}

abstract final class AppTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppPalette.primary,
      brightness: Brightness.light,
      primary: AppPalette.primaryDark,
      secondary: AppPalette.stealth,
      surface: AppPalette.lightSurface,
      error: AppPalette.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppPalette.lightBg,
      dividerColor: AppPalette.lightDivider,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.lightSurface,
        foregroundColor: Color(0xFF101820),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppPalette.lightDivider),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.lightSurfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      extensions: const [
        ChatBubbleColors(
          incoming: AppPalette.lightIncoming,
          outgoing: AppPalette.lightOutgoing,
          rail: AppPalette.lightRail,
          chatCanvas: AppPalette.lightBg,
          surfaceAlt: AppPalette.lightSurfaceAlt,
          subtleText: Color(0xFF5D6D7E),
          outgoingMeta: Color(0xFF4F8A4F),
        ),
      ],
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppPalette.primary,
      brightness: Brightness.dark,
      primary: AppPalette.primary,
      secondary: AppPalette.stealth,
      surface: AppPalette.darkSurface,
      error: AppPalette.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppPalette.darkBg,
      dividerColor: AppPalette.darkDivider,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.darkSurface,
        foregroundColor: Color(0xFFEAF2F8),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppPalette.darkDivider),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.darkSurfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      extensions: const [
        ChatBubbleColors(
          incoming: AppPalette.darkIncoming,
          outgoing: AppPalette.darkOutgoing,
          rail: AppPalette.darkRail,
          chatCanvas: AppPalette.darkBg,
          surfaceAlt: AppPalette.darkSurfaceAlt,
          subtleText: Color(0xFF8AA0B5),
          outgoingMeta: Color(0xFF8CC4E8),
        ),
      ],
    );
  }
}

@immutable
class ChatBubbleColors extends ThemeExtension<ChatBubbleColors> {
  const ChatBubbleColors({
    required this.incoming,
    required this.outgoing,
    required this.rail,
    required this.chatCanvas,
    required this.surfaceAlt,
    required this.subtleText,
    required this.outgoingMeta,
  });

  final Color incoming;
  final Color outgoing;
  final Color rail;
  final Color chatCanvas;
  final Color surfaceAlt;
  final Color subtleText;
  final Color outgoingMeta;

  static ChatBubbleColors of(BuildContext context) =>
      Theme.of(context).extension<ChatBubbleColors>()!;

  @override
  ChatBubbleColors copyWith({
    Color? incoming,
    Color? outgoing,
    Color? rail,
    Color? chatCanvas,
    Color? surfaceAlt,
    Color? subtleText,
    Color? outgoingMeta,
  }) {
    return ChatBubbleColors(
      incoming: incoming ?? this.incoming,
      outgoing: outgoing ?? this.outgoing,
      rail: rail ?? this.rail,
      chatCanvas: chatCanvas ?? this.chatCanvas,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      subtleText: subtleText ?? this.subtleText,
      outgoingMeta: outgoingMeta ?? this.outgoingMeta,
    );
  }

  @override
  ChatBubbleColors lerp(ThemeExtension<ChatBubbleColors>? other, double t) {
    if (other is! ChatBubbleColors) return this;
    return ChatBubbleColors(
      incoming: Color.lerp(incoming, other.incoming, t)!,
      outgoing: Color.lerp(outgoing, other.outgoing, t)!,
      rail: Color.lerp(rail, other.rail, t)!,
      chatCanvas: Color.lerp(chatCanvas, other.chatCanvas, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      outgoingMeta: Color.lerp(outgoingMeta, other.outgoingMeta, t)!,
    );
  }
}
