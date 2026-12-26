import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// 柔和暖调阴影，避免 Android 默认 elevation 发灰生硬
abstract final class AppShadows {
  static List<BoxShadow> get card => [
        BoxShadow(
          color: AppColors.shadowWarm.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: AppColors.shadowWarm.withValues(alpha: 0.025),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get navBar => [
        BoxShadow(
          color: AppColors.shadowWarm.withValues(alpha: 0.07),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ];

  static List<BoxShadow> get fab => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.36),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: AppColors.shadowWarm.withValues(alpha: 0.12),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ];
}
