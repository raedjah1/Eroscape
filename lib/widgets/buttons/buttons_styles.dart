import 'package:flutter/material.dart';
import 'package:pov/themes/constants.dart'; // Import your constants if needed

final ButtonStyle commonButtonStyle = ElevatedButton.styleFrom(
  backgroundColor: primaryColorLight,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  ),
  padding: const EdgeInsets.symmetric(vertical: 16),
  shadowColor: Colors.black.withOpacity(0.25),
  elevation: 4,
);
