import 'package:material_ui/material_ui.dart';

/// All app colours live here, so the look can be changed in one place.
abstract final class AppColors {
  static const background = Color(0xFF08060D);
  static const surface = Color(0xFF151022);
  static const card = Color(0xFF120E1E);
  static const cardBorder = Color(0xFF241C38);
  static const border = Color(0xFF2B2240);
  static const bannerBorder = Color(0xFF3A2A63);
  static const navBackground = Color(0xFF100C1A);
  static const navPill = Color(0xFF35206B);
  static const purple = Color(0xFF7C3AED);
  static const violet = Color(0xFF9B6DFF);
  static const link = Color(0xFFB9A2FF);
  static const upcoming = Color(0xFFC4A8FF);
  static const lavender = Color(0xFFD5C7FF);
  static const text = Color(0xFFF4F0FF);
  static const mutedText = Color(0xFFA79FC0);
  static const navInactive = Color(0xFF928AAB);
}

ThemeData buildAppTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Outfit',
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: Brightness.dark,
      surface: AppColors.background,
      onSurface: AppColors.text,
    ),
  );
}
