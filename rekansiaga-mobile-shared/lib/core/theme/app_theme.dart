import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTheme {
  static const brandPrimary = Color(0xFF0F6674);
  static const brandSecondary = Color(0xFF243B53);
  static const brandAccent = Color(0xFFF4B860);
  static const lightBackground = Color(0xFFF7F9FA);
  static const darkBackground = Color(0xFF101D24);
  static const lightTint = Color(0xFFE0F2F3);
  static const darkSurface = Color(0xFF172A33);
  static const border = Color(0xFFD9E2E5);
  static const darkBorder = Color(0xFF3B515B);

  static final ThemeData light = _buildTheme(Brightness.light);
  static final ThemeData dark = _buildTheme(Brightness.dark);

  static const pagePadding = 20.0;
  static const sectionGap = 24.0;
  static const cardPadding = 16.0;

  static ThemeData _buildTheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: brandPrimary,
          brightness: brightness,
          secondary: brandSecondary,
          surface: isLight ? Colors.white : darkSurface,
        ).copyWith(
          primary: isLight ? brandPrimary : const Color(0xFF7DD8DF),
          onPrimary: isLight ? Colors.white : const Color(0xFF07343C),
          primaryContainer: isLight ? lightTint : const Color(0xFF153F48),
          onPrimaryContainer: isLight
              ? const Color(0xFF084B57)
              : const Color(0xFFA2E5E9),
          secondary: isLight ? brandSecondary : const Color(0xFFBED4E8),
          onSecondary: isLight ? Colors.white : const Color(0xFF172C42),
          tertiary: isLight ? brandAccent : const Color(0xFFEFC080),
          onTertiary: isLight
              ? const Color(0xFF3F2A0B)
              : const Color(0xFF3A2B0B),
          tertiaryContainer: isLight
              ? const Color(0xFFFEF3C7)
              : const Color(0xFF3A2B0B),
          onTertiaryContainer: isLight
              ? const Color(0xFF854D0E)
              : const Color(0xFFFDE68A),
          error: isLight ? const Color(0xFFB42318) : const Color(0xFFFDA29B),
          errorContainer: isLight
              ? const Color(0xFFFEE4E2)
              : const Color(0xFF4A211F),
          onErrorContainer: isLight
              ? const Color(0xFF7A271A)
              : const Color(0xFFFEE4E2),
          outline: isLight ? const Color(0xFF71838C) : const Color(0xFF8299A4),
          outlineVariant: isLight ? border : darkBorder,
          surface: isLight ? Colors.white : darkSurface,
          surfaceContainerLowest: isLight
              ? Colors.white
              : const Color(0xFF101D24),
          surfaceContainer: isLight
              ? const Color(0xFFEFF4F5)
              : const Color(0xFF203640),
        );
    final outlineColor = colorScheme.outlineVariant;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: outlineColor),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isLight ? lightBackground : darkBackground,
      fontFamily: GoogleFonts.inter().fontFamily,
      applyElevationOverlayColor: false,
      textTheme: ThemeData(brightness: brightness).textTheme
          .apply(
            fontFamily: GoogleFonts.inter().fontFamily,
            bodyColor: colorScheme.onSurface,
            displayColor: colorScheme.onSurface,
          )
          .copyWith(
            headlineMedium: GoogleFonts.inter(
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
            headlineSmall: GoogleFonts.inter(
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
            titleLarge: GoogleFonts.inter(
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
            titleMedium: GoogleFonts.inter(
              fontSize: 17,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
            bodyLarge: GoogleFonts.inter(
              fontSize: 16,
              height: 1.55,
              color: colorScheme.onSurface,
            ),
            bodyMedium: GoogleFonts.inter(
              fontSize: 14,
              height: 1.5,
              color: colorScheme.onSurface,
            ),
            bodySmall: GoogleFonts.inter(
              fontSize: 13,
              height: 1.45,
              color: colorScheme.onSurfaceVariant,
            ),
            labelLarge: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        elevation: 0,
        height: 76,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.inter(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? Colors.white : colorScheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: BorderSide(color: colorScheme.outline),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
