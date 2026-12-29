import 'package:flutter/material.dart';

/// Soft steel-slate & frosted liquid-glass palette (Light default + Dark glass).
abstract final class AppPalette {
  // Primary steel-slate & accents
  static const Color slate = Color(0xFF475F80);
  static const Color slateDark = Color(0xFF334966);
  static const Color slateLight = Color(0xFF5D7698);
  static const Color sageBg = Color(0xFFD6ECE1);
  static const Color sageText = Color(0xFF1E5E43);
  static const Color mint = Color(0xFF4CC38A);
  static const Color amber = Color(0xFFD97724);
  static const Color rust = Color(0xFFD45B3E);
  static const Color sky = Color(0xFF2E86DE);
  static const Color violet = Color(0xFF7B6FE0);
  static const Color teal = Color(0xFF1F9D8F);
  static const Color red = Color(0xFFDC4C4C);
  static const Color green = Color(0xFF3DBB6B);
  static const Color orange = Color(0xFFE07A3F);
  static const Color blueLight = Color(0xFF3E7CB1);
}

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.slate,
      brightness: Brightness.light,
      primary: AppPalette.slate,
      secondary: AppPalette.teal,
      surface: Colors.white,
      error: AppPalette.red,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFDDE3F7),
      dividerColor: const Color(0xFFE5EAF2),
      splashFactory: InkSparkle.splashFactory,
      textTheme: _textTheme(
        const Color(0xFF1F2B3D),
        const Color(0xFF6B7A90),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF1F2B3D),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xF7FFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xF7FFFFFF),
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      extensions: const [
        TonyColors(
          isDark: false,
          panelBg: Color(0x66FFFFFF),
          panelBorder: Color(0x99FFFFFF),
          cardBg: Color(0x6EFFFFFF),
          cardBorder: Color(0x66FFFFFF),
          hover: Color(0x99FFFFFF),
          selectedStart: Color(0xC9567094),
          selectedEnd: Color(0xD4395173),
          onSelected: Colors.white,
          inputFill: Color(0x66FFFFFF),
          hairline: Color(0x44FFFFFF),
          incomingBubble: Color(0x88FFFFFF),
          outgoingStart: Color(0xC9567196),
          outgoingEnd: Color(0xD42F4668),
          textPrimary: Color(0xFF192434),
          textSubtle: Color(0xFF4F6078),
          metaOutgoing: Color(0xFFDCE8F6),
          accent: AppPalette.slate,
          accentSoft: Color(0x88DCE5F1),
          sageBg: Color(0xB8CBEBD9),
          sageText: AppPalette.sageText,
          datePill: Color(0xBCFFFFFF),
          datePillText: Color(0xFF334155),
          backdropA: Color(0xFFBCC7F7),
          backdropB: Color(0xFFD8ECF8),
          backdropC: Color(0xFFFADBD0),
          meshTop: Color(0x33FFFFFF),
          meshPeach: Color(0x33FFD1BC),
          meshMint: Color(0x33B8F2D6),
          panelShadow: Color(0x24334E73),
        ),
      ],
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6D91C4),
      brightness: Brightness.dark,
      primary: const Color(0xFF7CA4DB),
      secondary: AppPalette.teal,
      surface: const Color(0xFF161F2D),
      error: AppPalette.red,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0E1420),
      dividerColor: const Color(0xFF233044),
      splashFactory: InkSparkle.splashFactory,
      textTheme: _textTheme(
        const Color(0xFFF0F4FA),
        const Color(0xFF8B9CB5),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFF0F4FA),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xF0182233),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xF21D283B),
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      extensions: const [
        TonyColors(
          isDark: true,
          panelBg: Color(0x61141E30),
          panelBorder: Color(0x2EB8D4F8),
          cardBg: Color(0x4A1C293F),
          cardBorder: Color(0x24AECAEF),
          hover: Color(0x6B283A57),
          selectedStart: Color(0xB85B7FA9),
          selectedEnd: Color(0xC4334D70),
          onSelected: Colors.white,
          inputFill: Color(0x4F223149),
          hairline: Color(0x24A4C1E8),
          incomingBubble: Color(0x6B1F2E46),
          outgoingStart: Color(0xBF5A7BA6),
          outgoingEnd: Color(0xCC304A6E),
          textPrimary: Color(0xFFF3F7FC),
          textSubtle: Color(0xFF9EB0CA),
          metaOutgoing: Color(0xFFD4E4F8),
          accent: Color(0xFF8AB4EE),
          accentSoft: Color(0x405E86BA),
          sageBg: Color(0x4D39B87A),
          sageText: Color(0xFF8BF0BD),
          datePill: Color(0x8C22324A),
          datePillText: Color(0xFFE2ECF8),
          backdropA: Color(0xFF131C36),
          backdropB: Color(0xFF0E1A2E),
          backdropC: Color(0xFF28192C),
          meshTop: Color(0x14FFFFFF),
          meshPeach: Color(0x1A9C546E),
          meshMint: Color(0x1A238F86),
          panelShadow: Color(0x70000000),
        ),
      ],
    );
  }

  static TextTheme _textTheme(Color primary, Color subtle) {
    return TextTheme(
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.15,
        color: primary,
      ),
      bodyLarge: TextStyle(fontSize: 14.5, height: 1.35, color: primary),
      bodyMedium: TextStyle(fontSize: 13.5, height: 1.32, color: primary),
      bodySmall: TextStyle(fontSize: 12, color: subtle),
    );
  }
}

@immutable
class TonyColors extends ThemeExtension<TonyColors> {
  const TonyColors({
    required this.isDark,
    required this.panelBg,
    required this.panelBorder,
    required this.cardBg,
    required this.cardBorder,
    required this.hover,
    required this.selectedStart,
    required this.selectedEnd,
    required this.onSelected,
    required this.inputFill,
    required this.hairline,
    required this.incomingBubble,
    required this.outgoingStart,
    required this.outgoingEnd,
    required this.textPrimary,
    required this.textSubtle,
    required this.metaOutgoing,
    required this.accent,
    required this.accentSoft,
    required this.sageBg,
    required this.sageText,
    required this.datePill,
    required this.datePillText,
    required this.backdropA,
    required this.backdropB,
    required this.backdropC,
    required this.meshTop,
    required this.meshPeach,
    required this.meshMint,
    required this.panelShadow,
  });

  final bool isDark;
  final Color panelBg;
  final Color panelBorder;
  final Color cardBg;
  final Color cardBorder;
  final Color hover;
  final Color selectedStart;
  final Color selectedEnd;
  final Color onSelected;
  final Color inputFill;
  final Color hairline;
  final Color incomingBubble;
  final Color outgoingStart;
  final Color outgoingEnd;
  final Color textPrimary;
  final Color textSubtle;
  final Color metaOutgoing;
  final Color accent;
  final Color accentSoft;
  final Color sageBg;
  final Color sageText;
  final Color datePill;
  final Color datePillText;
  final Color backdropA;
  final Color backdropB;
  final Color backdropC;
  final Color meshTop;
  final Color meshPeach;
  final Color meshMint;
  final Color panelShadow;

  // Convenient aliases for existing screens
  Color get sidebar => panelBg;
  Color get header => Colors.transparent;
  Color get surfaceSheet => Colors.transparent;
  Color get selectedChat => selectedStart;
  Color get onSelectedChat => onSelected;

  static TonyColors of(BuildContext context) =>
      Theme.of(context).extension<TonyColors>()!;

  @override
  TonyColors copyWith({bool? isDark}) => this;

  @override
  TonyColors lerp(ThemeExtension<TonyColors>? other, double t) {
    if (other is! TonyColors) return this;
    return TonyColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      panelBg: Color.lerp(panelBg, other.panelBg, t)!,
      panelBorder: Color.lerp(panelBorder, other.panelBorder, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      hover: Color.lerp(hover, other.hover, t)!,
      selectedStart: Color.lerp(selectedStart, other.selectedStart, t)!,
      selectedEnd: Color.lerp(selectedEnd, other.selectedEnd, t)!,
      onSelected: Color.lerp(onSelected, other.onSelected, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      incomingBubble: Color.lerp(incomingBubble, other.incomingBubble, t)!,
      outgoingStart: Color.lerp(outgoingStart, other.outgoingStart, t)!,
      outgoingEnd: Color.lerp(outgoingEnd, other.outgoingEnd, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSubtle: Color.lerp(textSubtle, other.textSubtle, t)!,
      metaOutgoing: Color.lerp(metaOutgoing, other.metaOutgoing, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      sageBg: Color.lerp(sageBg, other.sageBg, t)!,
      sageText: Color.lerp(sageText, other.sageText, t)!,
      datePill: Color.lerp(datePill, other.datePill, t)!,
      datePillText: Color.lerp(datePillText, other.datePillText, t)!,
      backdropA: Color.lerp(backdropA, other.backdropA, t)!,
      backdropB: Color.lerp(backdropB, other.backdropB, t)!,
      backdropC: Color.lerp(backdropC, other.backdropC, t)!,
      meshTop: Color.lerp(meshTop, other.meshTop, t)!,
      meshPeach: Color.lerp(meshPeach, other.meshPeach, t)!,
      meshMint: Color.lerp(meshMint, other.meshMint, t)!,
      panelShadow: Color.lerp(panelShadow, other.panelShadow, t)!,
    );
  }
}
