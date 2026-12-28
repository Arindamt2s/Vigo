import 'package:flutter/material.dart';

/// Blue and white theme of the inspection screens.
abstract final class AppColors {
  static const primary = Color(0xFF1565C0);
  static const primaryLight = Color(0xFF1E88E5);
  static const stepInactive = Color(0xFFDCEAFB);
  static const tint = Color(0xFFEFF5FD);
  static const background = Color(0xFFF5F7FA);
  static const textDark = Color(0xFF1A2B3C);
  static const textMuted = Color(0xFF5F6D82);
  static const border = Color(0xFFDCE3EC);
  static const cardBorder = Color(0xFFE3EAF3);
  static const readOnlyFill = Color(0xFFEFF2F6);
  static const error = Color(0xFFD32F2F);
  static const success = Color(0xFF2E7D32);
  static const cosRepeat = Color(0xFF546E7A);
  static const notApplicable = Color(0xFFFFC107);
  
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1A1C22);
  
  static const errorSurface = Color(0xFFFCEEED);

  static const headerGradient = LinearGradient(
    colors: [primaryLight, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
