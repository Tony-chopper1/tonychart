import 'package:flutter/material.dart';

/// Refined Telegram-inspired color tokens for Daylight and Midnight Slate themes.
abstract final class AppPalette {
  // Primary accents
  static const Color blueLight = Color(0xFF3390EC);
  static const Color blueDark = Color(0xFF5EB5F7);
  static const Color green = Color(0xFF4DCD5E);
  static const Color amber = Color(0xFFF5A623);
  static const Color red = Color(0xFFE5504D);
  static const Color violet = Color(0xFF8C7AE6);
  static const Color teal = Color(0xFF26A69A);
  static const Color orange = Color(0xFFEF7D45);

  // Dark — Midnight Slate
  static const Color darkCanvas = Color(0xFF0E1621);
  static const Color darkWallpaperTint = Color(0xFF1A2838);
  static const Color darkSidebar = Color(0xFF17212B);
  static const Color darkHeader = Color(0xFF17212B);
  static const Color darkHover = Color(0xFF202B36);
  static const Color darkSelected = Color(0xFF2B5278);
  static const Color darkInput = Color(0xFF242F3D);
  static const Color darkDivider = Color(0xFF0D141C);
  static const Color darkHairline = Color(0xFF222E3A);
  static const Color darkIncoming = Color(0xFF182533);
  static const Color darkOutgoing = Color(0xFF2B5278);
  static const Color darkOutgoingAlt = Color(0xFF325E8A);
  static const Color darkText = Color(0xFFF5F7FA);
  static const Color darkSubtle = Color(0xFF7D8B99);
  static const Color darkMetaOut = Color(0xFF7DB0E0);

  // Light — Daylight
  static const Color lightCanvas = Color(0xFFDFEAF2);
  static const Color lightWallpaperTint = Color(0xFFC8D9E6);
  static const Color lightSidebar = Color(0xFFFFFFFF);
  static const Color lightHeader = Color(0xFFFFFFFF);
  static const Color lightHover = Color(0xFFF4F6F8);
  static const Color lightSelected = Color(0xFF3390EC);
  static const Color lightInput = Color(0xFFF1F3F5);
  static const Color lightDivider = Color(0xFFE6EAEE);
  static const Color lightHairline = Color(0xFFE8ECEF);
  static const Color lightIncoming = Color(0xFFFFFFFF);
  static const Color lightOutgoing = Color(0xFFEEFFDE);
  static const Color lightOutgoingAlt = Color(0xFFE1F7CC);
  static const Color lightText = Color(0xFF111820);
  static const Color lightSubtle = Color(0xFF707579);
  static const Color lightMetaOut = Color(0xFF4CA855);
}

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.blueLight,
      brightness: Brightness.light,
      primary: AppPalette.blueLight,
      secondary: AppPalette.violet,
      surface: AppPalette.lightSidebar,
      error: AppPalette.red,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.lightSidebar,
      dividerColor: AppPalette.lightDivider,
      splashFactory: InkSparkle.splashFactory,
      textTheme: _textTheme(AppPalette.lightText, AppPalette.lightSubtle),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.lightHeader,
        foregroundColor: AppPalette.lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.lightSidebar,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.lightSidebar,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppPalette.lightSidebar,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: const [
        TonyColors(
          sidebar: AppPalette.lightSidebar,
          header: AppPalette.lightHeader,
          canvas: AppPalette.lightCanvas,
          wallpaperTint: AppPalette.lightWallpaperTint,
          hover: AppPalette.lightHover,
          selectedChat: AppPalette.lightSelected,
          inputFill: AppPalette.lightInput,
          hairline: AppPalette.lightHairline,
          incomingBubble: AppPalette.lightIncoming,
          outgoingBubble: AppPalette.lightOutgoing,
          outgoingBubbleAlt: AppPalette.lightOutgoingAlt,
          textPrimary: AppPalette.lightText,
          textSubtle: AppPalette.lightSubtle,
          metaOutgoing: AppPalette.lightMetaOut,
          accent: AppPalette.blueLight,
          datePill: Color(0x4D3D5A73),
          surfaceSheet: Color(0xFFF3F5F7),
          onSelectedChat: Colors.white,
        ),
      ],
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.blueDark,
      brightness: Brightness.dark,
      primary: AppPalette.blueDark,
      secondary: AppPalette.violet,
      surface: AppPalette.darkSidebar,
      error: AppPalette.red,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.darkSidebar,
      dividerColor: AppPalette.darkDivider,
      splashFactory: InkSparkle.splashFactory,
      textTheme: _textTheme(AppPalette.darkText, AppPalette.darkSubtle),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.darkHeader,
        foregroundColor: AppPalette.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.darkSidebar,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.darkSidebar,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF1E2A36),
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: const [
        TonyColors(
          sidebar: AppPalette.darkSidebar,
          header: AppPalette.darkHeader,
          canvas: AppPalette.darkCanvas,
          wallpaperTint: AppPalette.darkWallpaperTint,
          hover: AppPalette.darkHover,
          selectedChat: AppPalette.darkSelected,
          inputFill: AppPalette.darkInput,
          hairline: AppPalette.darkHairline,
          incomingBubble: AppPalette.darkIncoming,
          outgoingBubble: AppPalette.darkOutgoing,
          outgoingBubbleAlt: AppPalette.darkOutgoingAlt,
          textPrimary: AppPalette.darkText,
          textSubtle: AppPalette.darkSubtle,
          metaOutgoing: AppPalette.darkMetaOut,
          accent: AppPalette.blueDark,
          datePill: Color(0x9917212B),
          surfaceSheet: Color(0xFF0E1621),
          onSelectedChat: Colors.white,
        ),
      ],
    );
  }

  static TextTheme _textTheme(Color primary, Color subtle) {
    return TextTheme(
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: primary,
      ),
      bodyLarge: TextStyle(fontSize: 14.5, height: 1.32, color: primary),
      bodyMedium: TextStyle(fontSize: 13.5, height: 1.3, color: primary),
      bodySmall: TextStyle(fontSize: 12, color: subtle),
    );
  }
}

@immutable
class TonyColors extends ThemeExtension<TonyColors> {
  const TonyColors({
    required this.sidebar,
    required this.header,
    required this.canvas,
    required this.wallpaperTint,
    required this.hover,
    required this.selectedChat,
    required this.inputFill,
    required this.hairline,
    required this.incomingBubble,
    required this.outgoingBubble,
    required this.outgoingBubbleAlt,
    required this.textPrimary,
    required this.textSubtle,
    required this.metaOutgoing,
    required this.accent,
    required this.datePill,
    required this.surfaceSheet,
    required this.onSelectedChat,
  });

  final Color sidebar;
  final Color header;
  final Color canvas;
  final Color wallpaperTint;
  final Color hover;
  final Color selectedChat;
  final Color inputFill;
  final Color hairline;
  final Color incomingBubble;
  final Color outgoingBubble;
  final Color outgoingBubbleAlt;
  final Color textPrimary;
  final Color textSubtle;
  final Color metaOutgoing;
  final Color accent;
  final Color datePill;
  final Color surfaceSheet;
  final Color onSelectedChat;

  static TonyColors of(BuildContext context) =>
      Theme.of(context).extension<TonyColors>()!;

  @override
  TonyColors copyWith({
    Color? sidebar,
    Color? header,
    Color? canvas,
    Color? wallpaperTint,
    Color? hover,
    Color? selectedChat,
    Color? inputFill,
    Color? hairline,
    Color? incomingBubble,
    Color? outgoingBubble,
    Color? outgoingBubbleAlt,
    Color? textPrimary,
    Color? textSubtle,
    Color? metaOutgoing,
    Color? accent,
    Color? datePill,
    Color? surfaceSheet,
    Color? onSelectedChat,
  }) {
    return TonyColors(
      sidebar: sidebar ?? this.sidebar,
      header: header ?? this.header,
      canvas: canvas ?? this.canvas,
      wallpaperTint: wallpaperTint ?? this.wallpaperTint,
      hover: hover ?? this.hover,
      selectedChat: selectedChat ?? this.selectedChat,
      inputFill: inputFill ?? this.inputFill,
      hairline: hairline ?? this.hairline,
      incomingBubble: incomingBubble ?? this.incomingBubble,
      outgoingBubble: outgoingBubble ?? this.outgoingBubble,
      outgoingBubbleAlt: outgoingBubbleAlt ?? this.outgoingBubbleAlt,
      textPrimary: textPrimary ?? this.textPrimary,
      textSubtle: textSubtle ?? this.textSubtle,
      metaOutgoing: metaOutgoing ?? this.metaOutgoing,
      accent: accent ?? this.accent,
      datePill: datePill ?? this.datePill,
      surfaceSheet: surfaceSheet ?? this.surfaceSheet,
      onSelectedChat: onSelectedChat ?? this.onSelectedChat,
    );
  }

  @override
  TonyColors lerp(ThemeExtension<TonyColors>? other, double t) {
    if (other is! TonyColors) return this;
    return TonyColors(
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      header: Color.lerp(header, other.header, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      wallpaperTint: Color.lerp(wallpaperTint, other.wallpaperTint, t)!,
      hover: Color.lerp(hover, other.hover, t)!,
      selectedChat: Color.lerp(selectedChat, other.selectedChat, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      incomingBubble: Color.lerp(incomingBubble, other.incomingBubble, t)!,
      outgoingBubble: Color.lerp(outgoingBubble, other.outgoingBubble, t)!,
      outgoingBubbleAlt:
          Color.lerp(outgoingBubbleAlt, other.outgoingBubbleAlt, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSubtle: Color.lerp(textSubtle, other.textSubtle, t)!,
      metaOutgoing: Color.lerp(metaOutgoing, other.metaOutgoing, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      datePill: Color.lerp(datePill, other.datePill, t)!,
      surfaceSheet: Color.lerp(surfaceSheet, other.surfaceSheet, t)!,
      onSelectedChat: Color.lerp(onSelectedChat, other.onSelectedChat, t)!,
    );
  }
}
