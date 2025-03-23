// Stub file for UIUtilityService
import 'package:flutter/material.dart';

class UIUtilityService {
  // Navigate to a screen
  static Future<dynamic> navigateTo(BuildContext context, Widget screen) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  // Show a toast message
  static void showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Show a dialog
  static Future<dynamic> showCustomDialog(BuildContext context, Widget dialog) {
    return showDialog(
      context: context,
      builder: (BuildContext context) => dialog,
    );
  }
} 