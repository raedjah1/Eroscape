import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';

TextTheme textTheme(TextTheme base) => base.copyWith(
      headlineLarge: base.headlineLarge!.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroyBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      headlineMedium: base.headlineMedium!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroyBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      headlineSmall: base.headlineSmall!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroySemiBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      bodyLarge: base.bodyLarge!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyRegular,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      bodyMedium: base.bodyMedium!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyRegular,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      bodySmall: base.bodySmall!.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyLight,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      titleLarge: base.titleLarge!.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroySemiBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      titleMedium: base.titleMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroySemiBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      titleSmall: base.titleSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroyMedium,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      labelLarge: base.labelLarge!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyMedium,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      labelMedium: base.labelMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyMedium,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      labelSmall: base.labelSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyRegular,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      displayLarge: base.displayLarge!.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.allRoundGothicBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      displayMedium: base.displayMedium!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.allRoundGothicBold,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
      displaySmall: base.displaySmall!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.allRoundGothicLight,
        fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji', 'Android Emoji', 'EmojiSymbols'],
      ),
    );
