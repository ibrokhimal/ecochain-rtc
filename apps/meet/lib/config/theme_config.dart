import 'package:flutter/material.dart';
import 'package:ecochain_meet_app/core/theme/app_palette.dart';

abstract final class ThemeConfig {
  static const Color seedColor = Color(0xFF2962FF);

  static const String? fontFamily = null;

  static const double radius = 14;
  static const double buttonHeight = 52;

  static const lightPalette = AppPalette(
    success: Color(0xFF1B873F),
    onSuccess: Colors.white,
    warning: Color(0xFFB25E00),
    onWarning: Colors.white,
    info: Color(0xFF0B69C7),
    onInfo: Colors.white,
  );

  static const darkPalette = AppPalette(
    success: Color(0xFF5BD68A),
    onSuccess: Color(0xFF00391A),
    warning: Color(0xFFFFB866),
    onWarning: Color(0xFF4A2800),
    info: Color(0xFF8CC8FF),
    onInfo: Color(0xFF00325A),
  );
}
