import 'package:material_ui/material_ui.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text_styles.dart';
import 'svg_icon.dart';

/// 5 槽位定制底部导航栏：拾光 / 日历 / 中央凸起圆形 `+` / 足迹 / 我的
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onComposeTap,
  });

  /// 0: 拾光, 1: 日历, 2: 足迹, 3: 我的
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onComposeTap;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.navBarSurface,
        boxShadow: AppShadows.navBar,
        border: const Border(
          top: BorderSide(color: AppColors.divider, width: 0.6),
        ),
      ),
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            _TabItem(
              icon: 'tab_home',
              label: '拾光',
              selected: currentIndex == 0,
              onTap: () => onTabSelected(0),
            ),
            _TabItem(
              icon: 'tab_calendar',
              label: '日历',
              selected: currentIndex == 1,
              onTap: () => onTabSelected(1),
            ),
            Expanded(
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, -8),
                  child: GestureDetector(
                    onTap: onComposeTap,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primaryLight, AppColors.primary],
                        ),
                        boxShadow: AppShadows.fab,
                        border: Border.all(
                          color: AppColors.navBarSurface,
                          width: 2.5,
                        ),
                      ),
                      child: const Center(
                        child: AppSvgIcon(
                          'plus',
                          size: 25,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _TabItem(
              icon: 'tab_footprint',
              label: '足迹',
              selected: currentIndex == 2,
              onTap: () => onTabSelected(2),
            ),
            _TabItem(
              icon: 'tab_profile',
              label: '我的',
              selected: currentIndex == 3,
              onTap: () => onTabSelected(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppSvgIcon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppTextStyles.tabLabel.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
