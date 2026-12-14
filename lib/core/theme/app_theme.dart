// The GetX MaterialApp API requires Flutter's ThemeData type.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const Color _primary = Color(0xFF6750A4);
  static const Color _onSurface = Color(0xFF1D1B20);
  static const Color _surface = Color(0xFFFFFBFE);
  static const Color _background = Color(0xFFF7F5FA);

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: _primary,
          brightness: Brightness.light,
          surface: _surface,
        ).copyWith(
          primary: _primary,
          onPrimary: Colors.white,
          onSurface: _onSurface,
        ),
    scaffoldBackgroundColor: _background,
    appBarTheme: const AppBarTheme(
      backgroundColor: _surface,
      foregroundColor: _onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    textTheme: Typography.material2021().black.apply(
      bodyColor: _onSurface,
      displayColor: _onSurface,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCAC4D0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primary, width: 2),
      ),
    ),
  );
}
