import 'package:flutter/material.dart';
import 'package:pov/themes/text_theme.dart';
import 'package:pov/themes/constants.dart';

final ThemeData lightTheme = _lightTheme();

ThemeData _lightTheme() {
  final ThemeData base = ThemeData.light();

  return base.copyWith(
    scaffoldBackgroundColor: backgroundColorLight,
    primaryColor: primaryColorLight,
    colorScheme: base.colorScheme.copyWith(
      primary: primaryColorLight,
      secondary: secondaryColorLight,
      surface: Colors.white,
      onPrimary: Colors.white,
      onSecondary: Colors.black,
      onSurface: Colors.black,
      error: const Color(0xFFEB5757),
      tertiary: const Color(0xFF94ADB8)
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: primaryColorLight,
      elevation: 1,
      systemOverlayStyle: base.appBarTheme.systemOverlayStyle,
      iconTheme: const IconThemeData(
        color: Colors.black,
      ),
      titleTextStyle: const TextStyle(
        color: Colors.black,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      actionsIconTheme: const IconThemeData(
        color: Colors.black,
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
