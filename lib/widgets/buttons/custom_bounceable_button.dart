import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:pov/themes/app_fonts.dart';

class CustomBounceableButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final String fontFamily;
  final EdgeInsetsGeometry padding;
  final bool isLoading;

  const CustomBounceableButton({
    super.key,
    required this.text,
    required this.onTap,
    this.backgroundColor = const Color(0xFFA4D33B),
    this.textColor = Colors.white,
    this.fontSize = 20,
    this.fontFamily = AppFonts.gilroyBold,
    this.padding = const EdgeInsets.symmetric(horizontal: 30.0, vertical: 10.0),
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Bounceable(
      scaleFactor: 0.8,
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: isLoading ? backgroundColor.withOpacity(0.7) : backgroundColor,
          borderRadius: BorderRadius.circular(200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              spreadRadius: 0,
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: isLoading 
          ? Center(
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(textColor),
                ),
              ),
            )
          : Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                color: textColor,
                fontFamily: fontFamily,
              ),
            ),
      ),
    );
  }
}