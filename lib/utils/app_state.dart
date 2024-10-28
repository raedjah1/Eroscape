import 'package:flutter/material.dart';

class AppState {
  // ValueNotifier to track if Highlights tab is active
  static final ValueNotifier<bool> isHighlightsActive = ValueNotifier(false);
}
