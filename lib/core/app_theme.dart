import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Warna dan tema dasar yang dipakai semua modul, supaya tampilan seragam.
const Color kGreen = Color(0xFF38761D);
const Color kDarkGreen = Color(0xFF18310C);
const Color kOrange = Color(0xFFF19C34);
const Color kBackground = Color(0xFFF6F6F2);

class AppTheme {
  const AppTheme._();

  static ThemeData get light {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: kGreen, secondary: kOrange),
      scaffoldBackgroundColor: kBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
      ),
      // Transisi halaman yang sama di semua platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      useMaterial3: true,
    );
  }
}
