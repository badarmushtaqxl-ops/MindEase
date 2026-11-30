import 'package:flutter/material.dart';

/// MindEase palette, taken from the design screenshots in docs/design/.
/// When Umayya's app is merged, HER theme is the source of truth: map these
/// names onto her colours and delete this file.
class AppColors {
  const AppColors._();

  // Brand greens
  static const primary = Color(0xFF2F5D50); // dark green: main button, header
  static const primaryDark = Color(0xFF1F3F36); // headings on cream
  static const primarySoft = Color(0xFF5E8C7C); // icons, secondary text accents
  static const mint = Color(0xFFE5EFE9); // selected card / consent box fill
  static const mintBorder = Color(0xFF9DBCAE); // selected card border

  // Surfaces
  static const cream = Color(0xFFF7F3EC); // page background
  static const surface = Color(0xFFFFFFFF); // cards
  static const inputFill = Color(0xFFFBFAF6); // text fields
  static const border = Color(0xFFDDE4DF); // card + field outline

  // Text
  static const text = Color(0xFF1F2D28);
  static const textMuted = Color(0xFF6B7A74);

  // Role colours (role selector, demo buttons)
  static const studentBg = mint;
  static const studentFg = primary;
  static const counselorBg = Color(0xFFEEE8F6);
  static const counselorFg = Color(0xFF6A4C93);
  static const adminBg = Color(0xFFFBE9E1);
  static const adminFg = Color(0xFFB0392E);

  // Stress levels — always shown with a word and an icon too, never colour alone.
  static const levelLow = Color(0xFF4C9A6A);
  static const levelModerate = Color(0xFFD99A2B);
  static const levelHigh = Color(0xFFC8553D);

  static const error = Color(0xFFB3261E);
}
