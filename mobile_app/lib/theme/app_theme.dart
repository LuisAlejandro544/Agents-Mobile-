// Definición del sistema de diseño, paletas de colores y tipografía para Kinetik Agent.
// Soporta Modo Claro, Modo Oscuro y tres paletas de acento seleccionables en tiempo real,
// manteniendo alto contraste, superficies táctiles definidas y tipografía legible en móvil.

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/agent_models.dart';

class AppTheme {
  static ColorScheme _buildScheme(Brightness brightness, AccentPalette palette) {
    final bool isDark = brightness == Brightness.dark;

    switch (palette) {
      case AccentPalette.cobalt:
        return isDark
            ? const ColorScheme.dark(
                primary: Color(0xFF60A5FA),
                onPrimary: Color(0xFF061B3A),
                primaryContainer: Color(0xFF172C4D),
                onPrimaryContainer: Color(0xFFD7E8FF),
                secondary: Color(0xFF2DD4BF),
                onSecondary: Color(0xFF042622),
                secondaryContainer: Color(0xFF123635),
                onSecondaryContainer: Color(0xFFA7F3D0),
                tertiary: Color(0xFFFBBF24),
                onTertiary: Color(0xFF2B1B00),
                surface: Color(0xFF0B101B),
                onSurface: Color(0xFFF1F5F9),
                surfaceContainerLow: Color(0xFF121928),
                surfaceContainer: Color(0xFF172033),
                surfaceContainerHigh: Color(0xFF1F2B42),
                onSurfaceVariant: Color(0xFF94A3B8),
                outline: Color(0xFF2B3954),
                outlineVariant: Color(0xFF1E293B),
                error: Color(0xFFF87171),
                onError: Color(0xFF3B0909),
              )
            : const ColorScheme.light(
                primary: Color(0xFF2563EB),
                onPrimary: Color(0xFFFFFFFF),
                primaryContainer: Color(0xFFDBEAFE),
                onPrimaryContainer: Color(0xFF1E3A8A),
                secondary: Color(0xFF0D9488),
                onSecondary: Color(0xFFFFFFFF),
                secondaryContainer: Color(0xFFCCFBF1),
                onSecondaryContainer: Color(0xFF115E59),
                tertiary: Color(0xFFD97706),
                onTertiary: Color(0xFFFFFFFF),
                surface: Color(0xFFF5F7FB),
                onSurface: Color(0xFF0F172A),
                surfaceContainerLow: Color(0xFFFFFFFF),
                surfaceContainer: Color(0xFFEDF1F8),
                surfaceContainerHigh: Color(0xFFE2E8F4),
                onSurfaceVariant: Color(0xFF475569),
                outline: Color(0xFFCBD5E1),
                outlineVariant: Color(0xFFE2E8F0),
                error: Color(0xFFDC2626),
                onError: Color(0xFFFFFFFF),
              );

      case AccentPalette.emerald:
        return isDark
            ? const ColorScheme.dark(
                primary: Color(0xFF34D399),
                onPrimary: Color(0xFF03261A),
                primaryContainer: Color(0xFF0E392B),
                onPrimaryContainer: Color(0xFFA7F3D0),
                secondary: Color(0xFF38BDF8),
                onSecondary: Color(0xFF062336),
                secondaryContainer: Color(0xFF103147),
                onSecondaryContainer: Color(0xFFBAE6FD),
                tertiary: Color(0xFFFBBF24),
                onTertiary: Color(0xFF2B1B00),
                surface: Color(0xFF091210),
                onSurface: Color(0xFFECFDF5),
                surfaceContainerLow: Color(0xFF101C19),
                surfaceContainer: Color(0xFF152420),
                surfaceContainerHigh: Color(0xFF1D312C),
                onSurfaceVariant: Color(0xFF94A3B8),
                outline: Color(0xFF28423B),
                outlineVariant: Color(0xFF1A2E29),
                error: Color(0xFFF87171),
                onError: Color(0xFF3B0909),
              )
            : const ColorScheme.light(
                primary: Color(0xFF059669),
                onPrimary: Color(0xFFFFFFFF),
                primaryContainer: Color(0xFFD1FAE5),
                onPrimaryContainer: Color(0xFF064E3B),
                secondary: Color(0xFF0284C7),
                onSecondary: Color(0xFFFFFFFF),
                secondaryContainer: Color(0xFFE0F2FE),
                onSecondaryContainer: Color(0xFF075985),
                tertiary: Color(0xFFD97706),
                onTertiary: Color(0xFFFFFFFF),
                surface: Color(0xFFF4F8F6),
                onSurface: Color(0xFF0F172A),
                surfaceContainerLow: Color(0xFFFFFFFF),
                surfaceContainer: Color(0xFFEAF2EE),
                surfaceContainerHigh: Color(0xFFDEEBE4),
                onSurfaceVariant: Color(0xFF475569),
                outline: Color(0xFFCBD5E1),
                outlineVariant: Color(0xFFE2E8F0),
                error: Color(0xFFDC2626),
                onError: Color(0xFFFFFFFF),
              );

      case AccentPalette.amber:
        return isDark
            ? const ColorScheme.dark(
                primary: Color(0xFFF59E0B),
                onPrimary: Color(0xFF2E1A00),
                primaryContainer: Color(0xFF442A07),
                onPrimaryContainer: Color(0xFFFDE68A),
                secondary: Color(0xFF60A5FA),
                onSecondary: Color(0xFF061B3A),
                secondaryContainer: Color(0xFF172C4D),
                onSecondaryContainer: Color(0xFFDBEAFE),
                tertiary: Color(0xFF34D399),
                onTertiary: Color(0xFF03261A),
                surface: Color(0xFF100E0B),
                onSurface: Color(0xFFF8FAFC),
                surfaceContainerLow: Color(0xFF181511),
                surfaceContainer: Color(0xFF211D17),
                surfaceContainerHigh: Color(0xFF2C261E),
                onSurfaceVariant: Color(0xFFA8A29E),
                outline: Color(0xFF3F362B),
                outlineVariant: Color(0xFF2A241D),
                error: Color(0xFFF87171),
                onError: Color(0xFF3B0909),
              )
            : const ColorScheme.light(
                primary: Color(0xFFD97706),
                onPrimary: Color(0xFFFFFFFF),
                primaryContainer: Color(0xFFFEF3C7),
                onPrimaryContainer: Color(0xFF78350F),
                secondary: Color(0xFF2563EB),
                onSecondary: Color(0xFFFFFFFF),
                secondaryContainer: Color(0xFFDBEAFE),
                onSecondaryContainer: Color(0xFF1E3A8A),
                tertiary: Color(0xFF059669),
                onTertiary: Color(0xFFFFFFFF),
                surface: Color(0xFFFAF7F2),
                onSurface: Color(0xFF1C1917),
                surfaceContainerLow: Color(0xFFFFFFFF),
                surfaceContainer: Color(0xFFF3EEE6),
                surfaceContainerHigh: Color(0xFFE9E1D5),
                onSurfaceVariant: Color(0xFF57534E),
                outline: Color(0xFFD6D3D1),
                outlineVariant: Color(0xFFE7E5E4),
                error: Color(0xFFDC2626),
                onError: Color(0xFFFFFFFF),
              );
    }
  }

  static ThemeData buildTheme(Brightness brightness, AccentPalette palette) {
    final scheme = _buildScheme(brightness, palette);
    final baseTextTheme = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true).textTheme
        : ThemeData.light(useMaterial3: true).textTheme;

    final interTheme = GoogleFonts.interTextTheme(baseTextTheme).apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    final textTheme = interTheme.copyWith(
      headlineSmall: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: interTheme.bodyLarge?.copyWith(fontSize: 15.5, height: 1.48),
      bodyMedium: interTheme.bodyMedium?.copyWith(fontSize: 14.2, height: 1.45),
      labelMedium: interTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        elevation: 2,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.inter(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
    );
  }
}
