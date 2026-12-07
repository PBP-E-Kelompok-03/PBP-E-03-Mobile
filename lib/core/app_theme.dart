import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Satu palet untuk semua modul (mengikuti desain Figma).
const Color kPrimaryGreen = Color(0xFF006C41);
const Color kHeaderDarkGreen = Color(0xFF072D1D);
const Color kBadgeOrange = Color(0xFFFF7918);
const Color kSurfaceSoft = Color(0xFFF7F9FF);

// Nama lama dipertahankan sebagai alias supaya semua modul memakai warna yang sama.
const Color kGreen = kPrimaryGreen;
const Color kDarkGreen = kHeaderDarkGreen;
const Color kOrange = kBadgeOrange;
const Color kBackground = kSurfaceSoft;

const Color kAccentMint = Color(0xFF40E576);
const Color kMintSoft = Color(0xFFE8F7F0);
const Color kInkDark = Color(0xFF121C2A);
const Color kMutedText = Color(0xFF3E4941);
const Color kBorderSoft = Color(0xFFE5E7EB);
const Color kBadgeYellowSoft = Color(0xFFFEF3C7);
const Color kBadgeYellowText = Color(0xFFB45309);
const Color kPickupRed = Color(0xFFDC2626);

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
