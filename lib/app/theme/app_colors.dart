import 'package:material_ui/material_ui.dart';

/// 「拾光记」全局色彩规范（暖米白手账风）
abstract final class AppColors {
  // 背景层
  static const Color background = Color(0xFFFAF6F0);
  static const Color headerSurface = Color(0xFFF6F1E9);
  static const Color navBarSurface = Color(0xFFFCF9F5);
  static const Color card = Color(0xFFFFFFFF);
  static const Color inputSurface = Color(0xFFF3ECE2);

  // 主强调色（焦糖燕麦棕）
  static const Color primary = Color(0xFFAE8B68);
  static const Color primaryPressed = Color(0xFF967350);
  static const Color primaryLight = Color(0xFFC4A584);
  static const Color primaryTint = Color(0xFFF3EBE1);

  // 边框与分割线
  static const Color divider = Color(0xFFECE3D8);
  static const Color border = Color(0xFFE4D9CB);
  static const Color timelineLine = Color(0xFFE5DACD);
  static const Color timelineNode = Color(0xFFBFA589);

  // 文字色阶
  static const Color textPrimary = Color(0xFF3A3128);
  static const Color textSecondary = Color(0xFF7B6F63);
  static const Color textMuted = Color(0xFFA99D90);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // 语义点缀
  static const Color heart = Color(0xFFDF6C66);
  static const Color weatherSun = Color(0xFFEDBF5A);
  static const Color weatherChipBg = Color(0xFFFBF3E0);
  static const Color moodChipBg = Color(0xFFF5EEE5);
  static const Color moodChipActiveBg = Color(0xFFF7EEDB);
  static const Color locationPin = Color(0xFFBE8D6B);
  static const Color tagBg = Color(0xFFF4EFE8);
  static const Color shadowWarm = Color(0xFF6E573E);
}
