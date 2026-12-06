// lib/theme/app_theme.dart
import 'package:material_ui/material_ui.dart';

class AppColors {
  static const teal = Color(0xFF315F56);
  static const tealDark = Color(0xFF264A43);
  static const tealLight = Color(0xFFA8C5AE);
  static const bgCream = Color(0xFFFAF5EC);
  static const bgGreen = Color(0xFFEAF1E8);
  static const bgPurple = Color(0xFFEEE8F2);
  static const bgBlue = Color(0xFFDCE9F4);
  static const textDark = Color(0xFF2C3E3A);
  static const textMid = Color(0xFF7B928C);
  static const textGray = Color(0xFF8EA39C);
  static const borderGreen = Color(0xFFD5E3DB);
  static const borderLight = Color(0xFFE5EFE8);
  static const red = Color(0xFFE88E83);
  static const redText = Color(0xFFA8453B);
  static const redBg = Color(0xFFF6E8DC);
  static const amber = Color(0xFFEAB368);
  static const green = Color(0xFF4FA878);
  static const blue = Color(0xFF5580A0);
  static const purple = Color(0xFF7F6B8F);
  static const gold = Color(0xFFF8C77F);
  static const phoneBorder = Color(0xFF2A4841);
}

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    surface: AppColors.bgCream,
  ),
  scaffoldBackgroundColor: AppColors.bgCream,
  fontFamily: 'Inter',
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.teal,
    foregroundColor: Colors.white,
    elevation: 0,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.teal,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
    ),
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: Colors.white,
    selectedItemColor: AppColors.teal,
    unselectedItemColor: AppColors.textGray,
    type: BottomNavigationBarType.fixed,
    elevation: 10,
  ),
);
