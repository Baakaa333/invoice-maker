import 'package:flutter/material.dart';

/// Semantic money & status palette:
/// - Emerald Green (`#059669`) for To Receive / Income / Paid
/// - Rose Red (`#E11D48`) for To Pay / Expense / Overdue
/// - Indigo/Blue (`#1E40AF`) for Sent / Info
/// - Amber (`#D97706`) for Partial / Low Stock
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.paidBackground,
    required this.paidForeground,
    required this.unpaidBackground,
    required this.unpaidForeground,
    required this.overdueBackground,
    required this.overdueForeground,
    required this.sentBackground,
    required this.sentForeground,
    required this.draftBackground,
    required this.draftForeground,
  });

  final Color paidBackground;
  final Color paidForeground;
  final Color unpaidBackground;
  final Color unpaidForeground;
  final Color overdueBackground;
  final Color overdueForeground;
  final Color sentBackground;
  final Color sentForeground;
  final Color draftBackground;
  final Color draftForeground;

  static const StatusColors light = StatusColors(
    paidBackground: Color(0xFFECFDF5),
    paidForeground: Color(0xFF047857),
    unpaidBackground: Color(0xFFFFFBEB),
    unpaidForeground: Color(0xFFB45309),
    overdueBackground: Color(0xFFFFF1F2),
    overdueForeground: Color(0xFFBE123C),
    sentBackground: Color(0xFFEFF6FF),
    sentForeground: Color(0xFF1E40AF),
    draftBackground: Color(0xFFF1F5F9),
    draftForeground: Color(0xFF475569),
  );

  static const StatusColors dark = StatusColors(
    paidBackground: Color(0xFF064E3B),
    paidForeground: Color(0xFF6EE7B7),
    unpaidBackground: Color(0xFF451A03),
    unpaidForeground: Color(0xFFFCD34D),
    overdueBackground: Color(0xFF4C0519),
    overdueForeground: Color(0xFFFDA4AF),
    sentBackground: Color(0xFF1E3A8A),
    sentForeground: Color(0xFF93C5FD),
    draftBackground: Color(0xFF1E293B),
    draftForeground: Color(0xFFCBD5E1),
  );

  @override
  StatusColors copyWith({
    Color? paidBackground,
    Color? paidForeground,
    Color? unpaidBackground,
    Color? unpaidForeground,
    Color? overdueBackground,
    Color? overdueForeground,
    Color? sentBackground,
    Color? sentForeground,
    Color? draftBackground,
    Color? draftForeground,
  }) {
    return StatusColors(
      paidBackground: paidBackground ?? this.paidBackground,
      paidForeground: paidForeground ?? this.paidForeground,
      unpaidBackground: unpaidBackground ?? this.unpaidBackground,
      unpaidForeground: unpaidForeground ?? this.unpaidForeground,
      overdueBackground: overdueBackground ?? this.overdueBackground,
      overdueForeground: overdueForeground ?? this.overdueForeground,
      sentBackground: sentBackground ?? this.sentBackground,
      sentForeground: sentForeground ?? this.sentForeground,
      draftBackground: draftBackground ?? this.draftBackground,
      draftForeground: draftForeground ?? this.draftForeground,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      paidBackground: Color.lerp(paidBackground, other.paidBackground, t)!,
      paidForeground: Color.lerp(paidForeground, other.paidForeground, t)!,
      unpaidBackground:
          Color.lerp(unpaidBackground, other.unpaidBackground, t)!,
      unpaidForeground:
          Color.lerp(unpaidForeground, other.unpaidForeground, t)!,
      overdueBackground:
          Color.lerp(overdueBackground, other.overdueBackground, t)!,
      overdueForeground:
          Color.lerp(overdueForeground, other.overdueForeground, t)!,
      sentBackground: Color.lerp(sentBackground, other.sentBackground, t)!,
      sentForeground: Color.lerp(sentForeground, other.sentForeground, t)!,
      draftBackground: Color.lerp(draftBackground, other.draftBackground, t)!,
      draftForeground: Color.lerp(draftForeground, other.draftForeground, t)!,
    );
  }
}

/// Minimalist fintech design system inspired by Stripe, Linear, and Karobar.
/// Crisp `#F8FAFC` light background, `#FFFFFF` cards, `#E2E8F0` soft 1px borders,
/// Indigo `#1E40AF` primary brand, Emerald `#059669` money-in, Rose `#E11D48` money-out.
class AppTheme {
  const AppTheme._();

  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  // Brand & Semantic Money Tokens
  static const Color primaryIndigo = Color(0xFF1E40AF);
  static const Color emeraldGreen = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color roseRed = Color(0xFFE11D48);
  static const Color roseSoft = Color(0xFFFFF1F2);
  static const Color amberWarning = Color(0xFFD97706);

  // Crisp Light Mode Tokens
  static const Color _lightGround = Color(0xFFF8FAFC);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSurfaceSubtle = Color(0xFFF1F5F9);
  static const Color _lightBorder = Color(0xFFE2E8F0);
  static const Color _lightInk = Color(0xFF0F172A);
  static const Color _lightInkMuted = Color(0xFF475569); // >7:1 contrast on white

  // Dark Mode Tokens
  static const Color _darkGround = Color(0xFF0B0F19);
  static const Color _darkSurface = Color(0xFF111827);
  static const Color _darkSurfaceSubtle = Color(0xFF1E293B);
  static const Color _darkBorder = Color(0xFF1F2937);
  static const Color _darkInk = Color(0xFFF8FAFC);
  static const Color _darkInkMuted = Color(0xFF94A3B8);

  static ThemeData get light => _buildTheme(
        brightness: Brightness.light,
        ground: _lightGround,
        surface: _lightSurface,
        surfaceSubtle: _lightSurfaceSubtle,
        border: _lightBorder,
        ink: _lightInk,
        inkMuted: _lightInkMuted,
        accent: primaryIndigo,
        onAccent: Colors.white,
        statusColors: StatusColors.light,
      );

  static ThemeData get dark => _buildTheme(
        brightness: Brightness.dark,
        ground: _darkGround,
        surface: _darkSurface,
        surfaceSubtle: _darkSurfaceSubtle,
        border: _darkBorder,
        ink: _darkInk,
        inkMuted: _darkInkMuted,
        accent: const Color(0xFF60A5FA),
        onAccent: const Color(0xFF0B1526),
        statusColors: StatusColors.dark,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color ground,
    required Color surface,
    required Color surfaceSubtle,
    required Color border,
    required Color ink,
    required Color inkMuted,
    required Color accent,
    required Color onAccent,
    required StatusColors statusColors,
  }) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: emeraldGreen,
      error: roseRed,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: inkMuted,
      outline: border,
      outlineVariant: border,
    ).copyWith(
      surfaceContainerLowest: surface,
      surfaceContainerLow: surfaceSubtle,
      surfaceContainer: surfaceSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: ground,
      extensions: [statusColors],
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: border, width: 1)),
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 18.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        height: 68,
        indicatorColor: accent.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : inkMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? accent : inkMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        indicatorColor: accent.withValues(alpha: 0.12),
        selectedIconTheme: IconThemeData(color: accent, size: 22),
        unselectedIconTheme: IconThemeData(color: inkMuted, size: 22),
        selectedLabelTextStyle: TextStyle(
          color: accent,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: inkMuted,
          fontWeight: FontWeight.w500,
          fontSize: 12.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        labelStyle: TextStyle(color: inkMuted, fontSize: 13.5),
        hintStyle:
            TextStyle(color: inkMuted.withValues(alpha: 0.75), fontSize: 13.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: roseRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: roseRed, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(40, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accent.withValues(alpha: 0.12),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
