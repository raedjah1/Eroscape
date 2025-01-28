import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';

TextTheme textTheme(TextTheme base) => base.copyWith(
      headlineLarge: base.headlineLarge!.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroyBold,
      ),
      headlineMedium: base.headlineMedium!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroyBold,
      ),
      headlineSmall: base.headlineSmall!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroySemiBold,
      ),
      bodyLarge: base.bodyLarge!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyRegular,
      ),
      bodyMedium: base.bodyMedium!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyRegular,
      ),
      bodySmall: base.bodySmall!.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyLight,
      ),
      titleLarge: base.titleLarge!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroySemiBold,
      ),
      titleMedium: base.titleMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroySemiBold,
      ),
      titleSmall: base.titleSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.gilroyMedium,
      ),
      labelLarge: base.labelLarge!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyMedium,
      ),
      labelMedium: base.labelMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyMedium,
      ),
      labelSmall: base.labelSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.gilroyRegular,
      ),
      displayLarge: base.displayLarge!.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.allRoundGothicBold,
      ),
      displayMedium: base.displayMedium!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.allRoundGothicBold,
      ),
      displaySmall: base.displaySmall!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w400,
        fontFamily: AppFonts.allRoundGothicLight,
      ),
    );
