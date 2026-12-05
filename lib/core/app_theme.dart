import 'package:flutter/material.dart';

ThemeData campusTheme(Brightness brightness, {bool english = false}) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB),
        brightness: brightness,
      ).copyWith(
        primary: Color(dark ? 0xFF8AB4F8 : 0xFF2563EB),
        onPrimary: Color(dark ? 0xFF10223D : 0xFFFFFFFF),
        primaryContainer: Color(dark ? 0xFF233B63 : 0xFFEFF6FF),
        onPrimaryContainer: Color(dark ? 0xFFD6E5FF : 0xFF1D4ED8),
        secondary: Color(dark ? 0xFF5EEAD4 : 0xFF0D9488),
        tertiary: Color(dark ? 0xFFC084FC : 0xFF7C3AED),
        surface: Color(dark ? 0xFF171E2A : 0xFFFFFFFF),
        onSurface: Color(dark ? 0xFFF1F5F9 : 0xFF0F172A),
        onSurfaceVariant: Color(dark ? 0xFFAAB6C5 : 0xFF475569),
        surfaceContainerHighest: Color(dark ? 0xFF202A39 : 0xFFF1F5F9),
        outline: Color(dark ? 0xFF465366 : 0xFFCBD5E1),
        outlineVariant: Color(dark ? 0xFF303B4C : 0xFFE2E8F0),
        error: Color(dark ? 0xFFF87171 : 0xFFDC2626),
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: english ? 'Inter' : 'BNazanin',
    fontFamilyFallback: const ['Inter', 'BNazanin', 'sans-serif'],
  );
  return base.copyWith(
    scaffoldBackgroundColor: Color(dark ? 0xFF10141D : 0xFFF8FAFC),
    textTheme: base.textTheme.copyWith(
      titleLarge: base.textTheme.titleLarge!.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
      titleMedium: base.textTheme.titleMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      titleSmall: base.textTheme.titleSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: base.textTheme.bodyLarge!.copyWith(fontSize: 15, height: 1.4),
      bodyMedium: base.textTheme.bodyMedium!.copyWith(
        fontSize: 13,
        height: 1.4,
      ),
      bodySmall: base.textTheme.bodySmall!.copyWith(
        fontSize: 11,
        height: 1.4,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: base.textTheme.labelLarge!.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
      labelSmall: base.textTheme.labelSmall!.copyWith(fontSize: 10),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 72,
      centerTitle: false,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 40),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: scheme.surfaceContainerHighest,
      selectedColor: scheme.primaryContainer,
      labelStyle: base.textTheme.bodySmall!.copyWith(fontSize: 11),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
