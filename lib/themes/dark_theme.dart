import 'package:flutter/material.dart';
import 'package:pov/themes/text_theme.dart';
import 'package:pov/themes/constants.dart';

final darkTheme = _darkTheme();

ThemeData _darkTheme() {
  final base = ThemeData.dark();

  return base.copyWith(
    scaffoldBackgroundColor: backgroundColorDark,
    primaryColor: primaryColorDark,
    colorScheme: base.colorScheme.copyWith(
      primary: primaryColorDark,
      secondary: secondaryColorDark,
      surface: surfaceColorDark,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: Colors.white,
      error: const Color(0xFFEB5757),
      tertiary: const Color(0xFF94ADB8)
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: primaryColorDark,
      elevation: 1,
      systemOverlayStyle: base.appBarTheme.systemOverlayStyle,
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      actionsIconTheme: const IconThemeData(
        color: Colors.white,
      ),
    ),
    textTheme: textTheme(base.textTheme),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 0.5,
        foregroundColor: Colors.white,
        backgroundColor: primaryColorLight,
        fixedSize: const Size(300, 40),
      ),
    ),
  );
}
