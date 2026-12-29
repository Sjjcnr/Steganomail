import 'package:flutter/material.dart';

/// 4-tier OLED Cyber-Vault / SecOps theme tokens aligned with `stego_icon.png`.
///
/// Offline-safe: relies strictly on system sans + system monospace families
/// with tabular figures for telemetry, byte counts, and cryptographic metadata.
class VaultTheme {
  VaultTheme._();

  // Surface elevation tiers (darkest -> highest)
  static const Color bgDark = Color(0xFF070B14); // Tier 0: OLED canvas
  static const Color sidebarBg = Color(0xFF0C1220); // Tier 1: AppBar / Nav / Sheet / Track
  static const Color cardBg = Color(0xFF111827); // Tier 2: Primary card surface
  static const Color surfaceElevated = Color(0xFF162033); // Tier 3: Active pills / inset chips

  // Hairline borders
  static const Color cardBorder = Color(0x18FFFFFF); // ~9.4% white hairline
  static const Color borderSubtle = Color(0x12FFFFFF); // ~7% subtle separator
  static const Color activeCyanBorder = Color(0x5922D3EE); // ~35% cyan rim

  // Brand & semantic accents
  static const Color cyberCyan = Color(0xFF22D3EE);
  static const Color cyberHover = Color(0xFF0EA5E9);
  static const Color onCyan = Color(0xFF04131A); // 10.44:1 contrast on cyberCyan

  static const Color matrixGreen = Color(0xFF10B981);
  static const Color greenHover = Color(0xFF059669);
  static const Color emeraldText = Color(0xFF34D399); // 9.23:1 contrast on cardBg
  static const Color onEmerald = Color(0xFF03150E); // 7.41:1 contrast on matrixGreen

  static const Color purpleAccent = Color(0xFF7C3AED); // 5.70:1 with white text
  static const Color violetText = Color(0xFFA78BFA); // 6.52:1 contrast on cardBg

  static const Color amberWarn = Color(0xFFFBBF24); // 10.63:1 contrast on cardBg
  static const Color onAmber = Color(0xFF04131A);

  static const Color dangerRed = Color(0xFFEF4444);
  static const Color dangerBg = Color(0xFF221015);
  static const Color dangerText = Color(0xFFFCA5A5); // 9.60:1 contrast on dangerBg

  static const Color textMain = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);

  // Spacing & radius tokens (4/8dp rhythm)
  static const double padScreen = 16;
  static const double padCard = 16;
  static const double gapCards = 12;
  static const double gapInline = 8;

  static const double radiusCard = 16;
  static const double radiusControl = 12;
  static const double radiusInset = 10;
  static const double radiusSheet = 24;
  static const double radiusPill = 999;

  /// Respects platform reduced-motion settings.
  static Duration animDuration(BuildContext context, int ms) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ms);
  }

  /// Tabular monospace style for telemetry badges, byte counts, and PEM snippets.
  static TextStyle mono({
    double size = 11,
    FontWeight weight = FontWeight.w600,
    Color color = textMuted,
    double letterSpacing = 0.2,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: cyberCyan,
        onPrimary: onCyan,
        secondary: matrixGreen,
        onSecondary: onEmerald,
        tertiary: purpleAccent,
        onTertiary: Colors.white,
        surface: sidebarBg,
        onSurface: textMain,
        surfaceContainerHighest: surfaceElevated,
        outline: cardBorder,
        outlineVariant: borderSubtle,
        error: dangerRed,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: sidebarBg,
        foregroundColor: textMain,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardTheme(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: cardBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: cardBorder,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgDark,
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        labelStyle: const TextStyle(color: textMuted, fontSize: 13),
        floatingLabelStyle: const TextStyle(color: cyberCyan, fontSize: 12.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: cyberCyan, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: dangerRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: dangerRed, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: cardBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(color: textMain, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          side: const BorderSide(color: activeCyanBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: sidebarBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet)),
          side: BorderSide(color: cardBorder),
        ),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: textMain,
        displayColor: textMain,
      ),
    );
  }
}
