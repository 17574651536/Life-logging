import 'package:material_ui/material_ui.dart';
import '../../app/theme/app_colors.dart';

class ChipPill extends StatelessWidget {
  const ChipPill({
    super.key,
    required this.label,
    this.leading,
    this.backgroundColor = AppColors.moodChipBg,
    this.textColor = AppColors.textSecondary,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.fontSize = 12,
    this.fontWeight = FontWeight.w500,
    this.onTap,
    this.onLongPress,
  });

  final String label;
  final Widget? leading;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final FontWeight fontWeight;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: textColor,
              height: 1.2,
            ),
          ),
        ],
      ),
    );

    if (onTap == null && onLongPress == null) return content;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: content,
    );
  }
}
