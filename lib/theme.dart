import 'package:flutter/material.dart';

final myLightTheme = _theme(Brightness.light);
final myDarkTheme = _theme(Brightness.dark);

ThemeData _theme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const navy = Color(0xFF0B1428);
  final page = dark ? navy : const Color(0xFFF8F9FC);
  final panel = dark ? const Color(0xFF152138) : Colors.white;
  final accent = dark ? const Color(0xFF83C5FF) : const Color(0xFF1765AD);
  final onAccent = dark ? navy : Colors.white;
  final colors = ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: navy,
    primary: accent,
    onPrimary: onAccent,
    secondary: accent,
    onSecondary: onAccent,
    surface: page,
    onSurface: dark ? const Color(0xFFF2F5FC) : const Color(0xFF162138),
    onSurfaceVariant: dark ? const Color(0xFFB9C4D8) : const Color(0xFF505D73),
    surfaceContainerLow: panel,
    surfaceContainer: panel,
    surfaceContainerHigh: panel,
    surfaceContainerHighest:
        dark ? const Color(0xFF25334C) : const Color(0xFFE7ECF4),
    outline: dark ? const Color(0xFF8F9DB6) : const Color(0xFF758096),
    outlineVariant: dark ? const Color(0xFF32405A) : const Color(0xFFD8DFEA),
  );
  final icons = IconThemeData(color: colors.onSurface);
  return ThemeData(
    colorScheme: colors,
    primaryColor: accent,
    scaffoldBackgroundColor: page,
    canvasColor: page,
    iconTheme: icons,
    primaryIconTheme: icons,
    dividerColor: colors.outlineVariant,
    appBarTheme: AppBarThemeData(
      backgroundColor: page,
      foregroundColor: colors.onSurface,
      scrolledUnderElevation: 0,
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      unselectedLabelStyle: const TextStyle(fontSize: 16),
      labelColor: accent,
      unselectedLabelColor: colors.onSurfaceVariant,
      indicatorColor: accent,
      dividerColor: colors.outlineVariant,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: page,
      selectedItemColor: accent,
      unselectedItemColor: colors.onSurfaceVariant,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: const InputDecorationThemeData(
      border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: panel),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: panel,
      modalBackgroundColor: panel,
    ),
  );
}
