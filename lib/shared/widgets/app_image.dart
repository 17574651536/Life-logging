import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import '../../app/theme/app_colors.dart';

/// 统一加载 asset 演示图或 Documents 下的相对路径图片
class AppMediaImage extends StatelessWidget {
  const AppMediaImage({
    super.key,
    required this.path,
    required this.isAsset,
    required this.documentsDir,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
  });

  final String path;
  final bool isAsset;
  final String documentsDir;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final double? width;
  final double? height;

  String get resolvedFilePath =>
      p.isAbsolute(path) ? path : p.join(documentsDir, path);

  @override
  Widget build(BuildContext context) {
    if (isAsset) {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorBuilder: (context, error, stack) => _placeholder(),
      );
    }

    final file = File(resolvedFilePath);
    return Image.file(
      file,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      errorBuilder: (context, error, stack) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.inputSurface,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.textMuted,
        size: 26,
      ),
    );
  }
}
