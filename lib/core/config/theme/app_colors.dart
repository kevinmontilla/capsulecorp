import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFFF26C0D); // Goku Orange
  static const Color secondary = Color(0xFF2F6DC2); // Vegeta Blue
  static const Color backgroundLight = Color(0xFFF0F2F5);
  static const Color backgroundDark = Color(0xFF1A1A1A);
  static const Color surfaceDark = Color(0xFF2D2D2D);
  static const Color capsuleGreen = Color(0xFF4ADE80); // Scouter Green
  static const Color accentCyan = Color(0xFF00F0FF);
  static const Color performanceGreen = Color(0xFF0BDA16);
  
  // Scouter Scanline Gradient estimate
  static const LinearGradient scanlineGradient = LinearGradient(
    colors: [
      Color.fromRGBO(74, 222, 128, 0), 
      Color.fromRGBO(74, 222, 128, 0.1), 
      Color.fromRGBO(74, 222, 128, 0)
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
