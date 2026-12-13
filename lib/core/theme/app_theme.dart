import 'package:flutter/material.dart';

/// Semantic status palette paired with icons and labels (never color alone).
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.paidBackground,
    required this.paidForeground,
    required this.unpaidBackground,
    required this.unpaidForeground,
    required this.overdueBackground,
    required this.overdueForeground,
  });

  final Color paidBackground;
  final Color paidForeground;
  final Color unpaidBackground;
  final Color unpaidForeground;
  final Color overdueBackground;
  final Color overdueForeground;

  static const StatusColors light = StatusColors(
    paidBackground: Color(0xFFE8F5EE),
    paidForeground: Color(0xFF135E38), // >7:1 contrast
    unpaidBackground: Color(0xFFFEF4E5),
    unpaidForeground: Color(0xFF8A4B08), // >6:1 contrast
    overdueBackground: Color(0xFFFDECEC),
    overdueForeground: Color(0xFF9E1C1C), // >7:1 contrast
  );

  static const StatusColors dark = StatusColors(
    paidBackground: Color(0xFF132F21),
    paidForeground: Color(0xFF7EE2A8),
    unpaidBackground: Color(0xFF33240C),
    unpaidForeground: Color(0xFFF7C26B),
    overdueBackground: Color(0xFF361518),
    overdueForeground: Color(0xFFF99B9B),
  );

  @override
  StatusColors copyWith({
    Color? paidBackground,
    Color? paidForeground,
    Color? unpaidBackground,
    Color? unpaidForeground,
    Color? overdueBackground,
    Color? overdueForeground,
  }) {
    return StatusColors(
      paidBackground: paidBackground ?? this.paidBackground,
      paidForeground: paidForeground ?? this.paidForeground,
      unpaidBackground: unpaidBackground ?? this.unpaidBackground,
      unpaidForeground: unpaidForeground ?? this.unpaidForeground,
      overdueBackground: overdueBackground ?? this.overdueBackground,
      overdueForeground: overdueForeground ?? this.overdueForeground,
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
    );
  }
}

/// Restrained, high-contrast Material 3 theme using system platform fonts
/// (100% offline) and tabular numerals for financial precision.
class AppTheme {
  const AppTheme._();

  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  // Light palette tokens
  static const Color _lightGround = Color(0xFFF6F7F9);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSurfaceSubtle = Color(0xFFF0F2F5);
  static const Color _lightBorder = Color(0xFFE2E5EC);
  static const Color _lightInk = Color(0xFF111827);
  static const Color _lightInkMuted = Color(0xFF4B5563); // 7.5:1 on white
  static const Color _lightAccent = Color(0xFF1D3B6B);

  // Dark palette tokens
  static const Color _darkGround = Color(0xFF0E1014);
  static const Color _darkSurface = Color(0xFF161920);
  static const Color _darkSurfaceSubtle = Color(0xFF1E222B);
  static const Color _darkBorder = Color(0xFF282E3A);
  static const Color _darkInk = Color(0xFFF3F4F6);
  static const Color _darkInkMuted = Color(0xFFA1A9B7); // 6.5:1 on darkSurface
  static const Color _darkAccent = Color(0xFF7CA7F8);

  static ThemeData get light => _buildTheme(
        brightness: Brightness.light,
        ground: _lightGround,
        surface: _lightSurface,
        surfaceSubtle: _lightSurfaceSubtle,
        border: _lightBorder,
        ink: _lightInk,
        inkMuted: _lightInkMuted,
        accent: _lightAccent,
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
        accent: _darkAccent,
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
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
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
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
        indicatorColor: accent.withValues(alpha: 0.14),
        selectedIconTheme: IconThemeData(color: accent, size: 22),
        unselectedIconTheme: IconThemeData(color: inkMuted, size: 22),
        selectedLabelTextStyle: TextStyle(
          color: accent,
          fontWeight: FontWeight.w600,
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
          vertical: 14,
        ),
        labelStyle: TextStyle(color: inkMuted, fontSize: 14),
        hintStyle: TextStyle(color: inkMuted.withValues(alpha: 0.8), fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: baseScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: baseScheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accent.withValues(alpha: 0.14),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        labelStyle: TextStyle(fontSize: 13, color: ink),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
