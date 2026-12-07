import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Design tokens of the admin portal: EVERY colour, shadow and radius the
/// admin screens use comes from here (never AppColors or a hex code in a
/// widget). One set now — [light], built from the app's green-and-cream
/// palette. A dark theme later = one more set (e.g. `AdminTokens.dark`) and
/// `ThemeData.extensions`; no widget changes. (Dark mode is NOT built yet.)
@immutable
class AdminTokens extends ThemeExtension<AdminTokens> {
  const AdminTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceHover,
    required this.border,
    required this.borderStrong,
    required this.shadow,
    required this.shadowHover,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.gold,
    required this.goldSoft,
    required this.sidebar,
    required this.sidebarActive,
    required this.sidebarText,
    required this.sidebarTextMuted,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.infoSoft,
    required this.highlight,
    required this.highlightSoft,
    required this.levelLow,
    required this.levelModerate,
    required this.levelHigh,
    required this.chartLine,
    required this.chartArea,
    required this.chartSecondary,
    required this.skeleton,
    required this.skeletonShine,
    required this.badge,
    required this.onBadge,
  });

  // Surfaces
  final Color canvas; // page background
  final Color surface; // cards
  final Color surfaceMuted; // table headers, inputs
  final Color surfaceHover; // row / item hover
  final Color border;
  final Color borderStrong; // hovered card
  final Color shadow;
  final Color shadowHover;

  // Text
  final Color text;
  final Color textMuted;
  final Color textSubtle;

  // Brand
  final Color accent; // dark green: main buttons, active things
  final Color accentSoft;
  final Color onAccent;

  // The ONE warm accent: highlights only (active menu marker, KPI icon
  // circles, the demo chip, the selected chart toggle, chart points).
  final Color gold;
  final Color goldSoft;

  // Sidebar
  final Color sidebar;
  final Color sidebarActive;
  final Color sidebarText;
  final Color sidebarTextMuted;

  // Status (each with a soft background)
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color info;
  final Color infoSoft;
  final Color highlight; // purple
  final Color highlightSoft;

  // Stress levels — always shown with a word too, never colour alone.
  final Color levelLow;
  final Color levelModerate;
  final Color levelHigh;

  // Charts
  final Color chartLine;
  final Color chartArea;
  final Color chartSecondary;

  // Loading skeletons
  final Color skeleton;
  final Color skeletonShine;

  // Counters in the menu
  final Color badge;
  final Color onBadge;

  static const radius = 18.0;
  static const radiusSmall = 12.0;
  static const gap = 24.0;

  static const light = AdminTokens(
    canvas: Color(0xFFF6F3EC),
    surface: AppColors.surface,
    surfaceMuted: AppColors.inputFill,
    surfaceHover: AppColors.bgGreen,
    border: AppColors.borderLight,
    borderStrong: AppColors.borderGreen,
    shadow: Color(0x0F264A43),
    shadowHover: Color(0x1F264A43),
    text: AppColors.textDark,
    textMuted: AppColors.textMid,
    textSubtle: AppColors.textGray,
    accent: AppColors.teal,
    accentSoft: AppColors.bgGreen,
    onAccent: Colors.white,
    gold: Color(0xFFD9A441),
    goldSoft: Color(0xFFFBF1DC),
    sidebar: AppColors.teal,
    sidebarActive: Color(0x26FFFFFF),
    sidebarText: Colors.white,
    sidebarTextMuted: Color(0xFFC5D8CF),
    success: AppColors.green,
    successSoft: AppColors.bgGreen,
    warning: Color(0xFFB87A28),
    warningSoft: Color(0xFFFBEFD9),
    danger: AppColors.redText,
    dangerSoft: AppColors.redBg,
    info: AppColors.blue,
    infoSoft: AppColors.bgBlue,
    highlight: AppColors.purple,
    highlightSoft: AppColors.bgPurple,
    levelLow: AppColors.levelLow,
    levelModerate: AppColors.levelModerate,
    levelHigh: AppColors.levelHigh,
    chartLine: AppColors.teal,
    chartArea: Color(0x33A8C5AE),
    chartSecondary: AppColors.tealLight,
    skeleton: Color(0xFFEDE9DF),
    skeletonShine: Color(0xFFF7F4EE),
    badge: AppColors.red,
    onBadge: Colors.white,
  );

  List<BoxShadow> shadowFor({bool hover = false}) => [
    BoxShadow(
      color: hover ? shadowHover : shadow,
      blurRadius: hover ? 22 : 12,
      offset: Offset(0, hover ? 6 : 2),
    ),
  ];

  /// The soft green band behind a page's header.
  LinearGradient get headerBand => LinearGradient(
    colors: [accentSoft, canvas],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  @override
  AdminTokens copyWith() => this;

  @override
  AdminTokens lerp(ThemeExtension<AdminTokens>? other, double t) =>
      t < 0.5 || other is! AdminTokens ? this : other;
}

extension AdminTokensOf on BuildContext {
  /// The admin design tokens (falls back to [AdminTokens.light]).
  AdminTokens get tokens =>
      Theme.of(this).extension<AdminTokens>() ?? AdminTokens.light;
}
