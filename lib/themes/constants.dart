import 'package:flutter/material.dart';

String rtmpStreamBaseUrl =
    'rtmp://global-live.mux.com:5222/app'; //add the stream key to this.
String liveStreamPlaybackUrl =
    'https://stream.mux.com/'; //add your playbaack id.m3u8
// String apiBaseUrl = 'http://127.0.0.1:8000/';
String apiBaseUrl = 'https://0587-129-59-122-31.ngrok-free.app/';
String streamingEnvBaseUrl = 'http://povstream-test.eba-ibzp3mwx.us-east-2.elasticbeanstalk.com';

// Default Images
const String defaultThumbnailUrl =
    'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png';

const primaryColorLight = Color(0xff5be2e8); // A bright, eye-catching teal
const primaryColorDark = Color(0xff3caea3); // A deeper, richer teal
const secondaryColorLight = Color(0xFFE0E0E0);
const secondaryColorDark = Color.fromARGB(255, 0, 0, 0);
const backgroundColorLight = Color(0xFFEFEFEF);
const backgroundColorDark = Color.fromARGB(255, 0, 0, 0);
const surfaceColorLight = Color(0xFFFFFFFF);
const surfaceColorDark = Color(0xFF1E1E1E);
//
//
//
// // Primary Colors (Used for prominent branding elements and primary UI components)
// const primaryColorLight = Color(0xff5be2e8); // A bright, eye-catching teal for light theme
// const primaryColorDark = Color(0xff3caea3);  // A deeper, richer teal for dark theme
//
// // Secondary Colors (Used for less prominent UI elements such as secondary buttons, borders, and highlights)
// const secondaryColorLight = Color(0xFFCFD8DC); // Lighter gray-blue for light theme
// const secondaryColorDark = Color(0xFF455A64);  // Slate gray for dark theme
//
// // Background Colors (Used as the primary background color for the app)
// const backgroundColorLight = Color(0xFFF5F5F0); // Soft neutral beige, warm and inviting for light theme
// const backgroundColorDark = Color(0xFF121212);  // Deep black for dark mode, providing a rich, immersive feel
//
// // Surface Colors (Used for surfaces like cards, sheets, and other raised elements)
// const surfaceColorLight = Color(0xFFFDFDFD);   // Ivory white, soft and easy on the eyes for light theme surfaces
// const surfaceColorDark = Color(0xFF1F1F1F);    // Dark gray-black for surfaces in dark mode, with good contrast against the background
//
// // Accent Colors (Used for actionable items like buttons, links, and interactive components)
// const accentColorLight = Color(0xFF1A73E8);    // Vibrant blue for primary action items in both themes
// const accentColorDark = Color(0xFF1A73E8);     // Same vibrant blue for dark theme for consistency across themes
//
// // Error Colors (Used for warnings and error states)
// const errorColorLight = Color(0xFFEF5350);     // Bright red for errors and warnings in the light theme
// const errorColorDark = Color(0xFFEF5350);      // Same bright red for errors and warnings in the dark theme
//
//
