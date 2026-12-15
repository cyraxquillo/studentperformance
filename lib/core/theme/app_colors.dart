import 'package:flutter/material.dart';

abstract final class PortalColors {
  static const brand = Color(0xFF4257C5);
  static const brandDeep = Color(0xFF273B9B);
  static const teal = Color(0xFF087F8C);
  static const coral = Color(0xFFE9785B);
  static const success = Color(0xFF177A50);
  static const warning = Color(0xFF9A5A00);
  static const danger = Color(0xFFB3261E);
  static const ink = Color(0xFF1A1D2B);
  static const mutedInk = Color(0xFF656A7B);
  static const canvas = Color(0xFFF6F7FC);

  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: brand,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFE1E5FF),
    onPrimaryContainer: Color(0xFF111E69),
    secondary: teal,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFC9F0F1),
    onSecondaryContainer: Color(0xFF002021),
    tertiary: coral,
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFFFDBD1),
    onTertiaryContainer: Color(0xFF3B0900),
    error: danger,
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFFCFCFF),
    onSurface: ink,
    onSurfaceVariant: mutedInk,
    outline: Color(0xFF777B8D),
    outlineVariant: Color(0xFFC6C8D6),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Color(0xFF2F303B),
    onInverseSurface: Color(0xFFF1F0FA),
    inversePrimary: Color(0xFFBAC3FF),
    surfaceTint: brand,
  );

  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFBAC3FF),
    onPrimary: Color(0xFF1F2D83),
    primaryContainer: Color(0xFF3749A5),
    onPrimaryContainer: Color(0xFFE1E5FF),
    secondary: Color(0xFF80D4D8),
    onSecondary: Color(0xFF003739),
    secondaryContainer: Color(0xFF005053),
    onSecondaryContainer: Color(0xFFC9F0F1),
    tertiary: Color(0xFFFFB5A0),
    onTertiary: Color(0xFF5C1908),
    tertiaryContainer: Color(0xFF7D2F1B),
    onTertiaryContainer: Color(0xFFFFDBD1),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF12131A),
    onSurface: Color(0xFFE4E2EC),
    onSurfaceVariant: Color(0xFFC6C6D4),
    outline: Color(0xFF9091A0),
    outlineVariant: Color(0xFF454651),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Color(0xFFE4E2EC),
    onInverseSurface: Color(0xFF2F303B),
    inversePrimary: brand,
    surfaceTint: Color(0xFFBAC3FF),
  );
}
