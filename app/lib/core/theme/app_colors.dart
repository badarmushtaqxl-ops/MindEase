import 'package:flutter/material.dart';

/// The ONE MindEase palette. Umayya's theme (legacy/umayya-flutter) is the
/// source of truth (CLAUDE.md §8): her values sit under our older names
/// (primary, cream, …) AND under her own names (teal, bgCream, …), so screens
/// moved from her app keep their look without a second colour file.
class AppColors {
  const AppColors._();

  // ── Her palette ────────────────────────────────────────────────────────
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

  // ── Names used by the check-in, diary, result and chat screens ─────────
  static const primary = teal; // dark green: main button, header
  static const primaryDark = tealDark; // headings on cream
  static const primarySoft = Color(0xFF50776C); // icons, secondary accents
  static const mint = bgGreen; // selected card / consent box fill
  static const mintBorder = tealLight; // selected card border

  static const cream = bgCream; // page background
  static const surface = Color(0xFFFFFFFF); // cards
  static const inputFill = Color(0xFFFDFBF7); // text fields
  static const border = borderGreen; // card + field outline

  static const text = textDark;
  static const textMuted = textMid;

  // Role colours (role selector, demo buttons)
  static const studentBg = mint;
  static const studentFg = primary;
  static const counselorBg = bgPurple;
  static const counselorFg = Color(0xFF6A4C93);
  static const adminBg = redBg;
  static const adminFg = redText;

  // Stress levels — always shown with a word and an icon too, never colour alone.
  static const levelLow = Color(0xFF3E8E63);
  static const levelModerate = Color(0xFFB87A28);
  static const levelHigh = Color(0xFFC95B50);

  static const error = Color(0xFFB3261E);
}
