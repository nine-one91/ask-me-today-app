// 앱 테마. UI_GUIDE.md §3 토큰을 ThemeData로 묶는다. 라이트 모드는 지원하지 않는다.

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const background = Color(0xFF0E0E10);
  static const surface = Color(0xFF1A1A1D);
  static const surfaceStrong = Color(0xFF242428);
  static const divider = Color(0xFF27272A);
  static const textPrimary = Color(0xFFF4F4F5);
  static const textBody = Color(0xFFD4D4D8);
  static const textMuted = Color(0xFFA1A1AA);
  static const textDisabled = Color(0xFF52525B);
  static const accent = Color(0xFF7FFFD4);
  static const onAccent = Color(0xFF0E0E10);
  static const success = Color(0xFF22C55E);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF60A5FA);
}

class AppSpacing {
  AppSpacing._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const base = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

class AppRadii {
  AppRadii._();
  static const sm = Radius.circular(8);
  static const md = Radius.circular(12);
  static const lg = Radius.circular(14);
  static const sheet = Radius.circular(20);
  static const pill = Radius.circular(28);
}

ThemeData buildDarkTheme() {
  const font = 'Pretendard';

  const textTheme = TextTheme(
    displaySmall: TextStyle(
      fontFamily: font,
      fontSize: 28,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontFamily: font,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontFamily: font,
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: AppColors.textBody,
      height: 1.5,
    ),
    bodyLarge: TextStyle(
      fontFamily: font,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: AppColors.textBody,
      height: 1.55,
    ),
    bodyMedium: TextStyle(
      fontFamily: font,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.textBody,
      height: 1.5,
    ),
    bodySmall: TextStyle(
      fontFamily: font,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
      height: 1.4,
    ),
    labelLarge: TextStyle(
      fontFamily: font,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontFamily: font,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.accent,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: font,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      error: AppColors.error,
      onError: AppColors.textPrimary,
    ),
    dividerColor: AppColors.divider,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
  );
}
