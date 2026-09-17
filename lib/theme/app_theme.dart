import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF4DB8D9);
  static const Color secondaryColor = Color(0xFF2E86AB);
  static const Color accentColor = Color(0xFFA8DADC);
  static const Color backgroundColor = Color(0xFFF0F8FF);
  static const Color textColor = Color(0xFF1D3557);

  static ThemeData lightTheme = ThemeData(
    primaryColor: primaryColor,
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: textColor,
      elevation: 0,
      iconTheme: IconThemeData(color: textColor),
    ),
  );
}
