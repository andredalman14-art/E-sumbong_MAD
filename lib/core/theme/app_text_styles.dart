import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// All text styles live here. To change the typeface (the Figma file looks
/// like Plus Jakarta Sans), edit [_base] only.
///
/// Note: change weights by calling a style below, not with `copyWith(
/// fontWeight: ...)`, because google_fonts resolves the font file by weight.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _base({
    required double size,
    required FontWeight weight,
    required Color color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle get screenHeading => _base(
      size: 24, weight: FontWeight.w700, color: AppColors.textPrimary);

  static TextStyle get welcomeHeading =>
      _base(size: 28, weight: FontWeight.w700, color: AppColors.white);

  static TextStyle get appBarTitle => _base(
      size: 18, weight: FontWeight.w700, color: AppColors.textPrimary);

  static TextStyle get sectionLabel => _base(
        size: 11,
        weight: FontWeight.w700,
        color: AppColors.primary,
        letterSpacing: 1.6,
      );

  static TextStyle get overline => _base(
        size: 10,
        weight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 1.2,
      );

  static TextStyle get brandName =>
      _base(size: 18, weight: FontWeight.w800, color: AppColors.dark);

  static TextStyle get wordmark => _base(
        size: 24,
        weight: FontWeight.w800,
        color: AppColors.wordmarkDark,
        letterSpacing: -0.3,
      );

  static TextStyle get description => _base(
        size: 13,
        weight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.45,
      );

  static TextStyle get inputLabel =>
      _base(size: 13, weight: FontWeight.w600, color: AppColors.textPrimary);

  static TextStyle get inputText =>
      _base(size: 14, weight: FontWeight.w500, color: AppColors.textPrimary);

  static TextStyle get prefixText =>
      _base(size: 14, weight: FontWeight.w500, color: AppColors.textSecondary);

  static TextStyle get placeholder => _base(
      size: 14,
      weight: FontWeight.w400,
      color: const Color(0xFFA3AAA6));

  static TextStyle get error =>
      _base(size: 12, weight: FontWeight.w500, color: AppColors.error);

  static TextStyle get button => _base(
        size: 15,
        weight: FontWeight.w700,
        color: AppColors.white,
        letterSpacing: 0.4,
      );

  static TextStyle get link =>
      _base(size: 13, weight: FontWeight.w700, color: AppColors.primary);

  static TextStyle get mutedSmall =>
      _base(size: 12, weight: FontWeight.w400, color: AppColors.textSecondary);

  static TextStyle get terms => _base(
        size: 12,
        weight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.4,
      );

  static TextStyle get termsLink => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
        height: 1.4,
        decoration: TextDecoration.underline,
        decorationColor: AppColors.primary,
      );

  static TextStyle get footer =>
      _base(size: 11, weight: FontWeight.w400, color: AppColors.textSecondary);

  static TextStyle get info => _base(
        size: 12,
        weight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.4,
      );

  static TextStyle get dialogTitle => _base(
        size: 20,
        weight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.25,
      );

  static TextStyle get policyHeading =>
      _base(size: 13, weight: FontWeight.w700, color: AppColors.textPrimary);
}
