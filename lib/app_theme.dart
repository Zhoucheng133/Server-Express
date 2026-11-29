import 'package:flutter/material.dart';

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(seedColor: const Color(0xFF00796E), brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xFF6CE0C8) : const Color(0xFF006E61),
        onPrimary: dark ? const Color(0xFF00382F) : Colors.white,
        primaryContainer: dark ? const Color(0xFF17483F) : const Color(0xFFD4F3E9),
        onPrimaryContainer: dark ? const Color(0xFFAFF4E1) : const Color(0xFF005342),
        secondary: dark ? const Color(0xFFB8B7FF) : const Color(0xFF5959A3),
        tertiary: dark ? const Color(0xFFFFBD84) : const Color(0xFF985315),
        surface: dark ? const Color(0xFF192329) : Colors.white,
        onSurface: dark ? const Color(0xFFE4ECEB) : const Color(0xFF192C32),
        onSurfaceVariant: dark ? const Color(0xFFAEBFC0) : const Color(0xFF52676C),
        outlineVariant: dark ? const Color(0xFF37474D) : const Color(0xFFD6E2E0),
      );
  final canvas = dark ? const Color(0xFF10191F) : const Color(0xFFF2F6F5);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  final theme = ThemeData(useMaterial3: true, colorScheme: colors, fontFamily: 'PuHui');
  return theme.copyWith(
    scaffoldBackgroundColor: canvas,
    appBarTheme: AppBarThemeData(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: canvas,
      foregroundColor: colors.onSurface,
      centerTitle: false,
      titleTextStyle: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.primaryContainer,
      elevation: 0,
      height: 70,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 2,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: canvas,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: BorderSide(width: 2, color: colors.primary)),
      border: field,
      hintStyle: TextStyle(color: colors.onSurfaceVariant),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: shape)),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 0,
        shape: shape,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(color: colors.surface, shape: shape),
    listTileTheme: ListTileThemeData(
      iconColor: colors.onSurfaceVariant,
      subtitleTextStyle: theme.textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: 1, space: 1),
  );
}
