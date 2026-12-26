import 'package:material_ui/material_ui.dart';
import '../../core/models/journal_models.dart';
import 'app_image.dart';
import 'photo_gallery_page.dart';

/// 自适应圆角图片网格：
/// 1张：16:9 横幅大图
/// 2张：双列圆角方图
/// 3张：三列圆角方图
/// 4张：2×2
/// 5+张：3列网格
class AdaptivePhotoGrid extends StatelessWidget {
  const AdaptivePhotoGrid({
    super.key,
    required this.media,
    required this.documentsDir,
    this.spacing = 6,
    this.borderRadius = 12,
    this.singleAspectRatio = 16 / 9.2,
  });

  final List<EntryMedia> media;
  final String documentsDir;
  final double spacing;
  final double borderRadius;
  final double singleAspectRatio;

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) return const SizedBox.shrink();

    if (media.length == 1) {
      return _buildTile(
        context,
        index: 0,
        child: AspectRatio(
          aspectRatio: singleAspectRatio,
          child: AppMediaImage(
            path: media.first.path,
            isAsset: media.first.isAsset,
            documentsDir: documentsDir,
          ),
        ),
      );
    }

    if (media.length == 2) {
      return Row(
        children: [
          Expanded(
            child: _buildTile(
              context,
              index: 0,
              child: AspectRatio(
                aspectRatio: 1.0,
                child: AppMediaImage(
                  path: media[0].path,
                  isAsset: media[0].isAsset,
                  documentsDir: documentsDir,
                ),
              ),
            ),
          ),
          SizedBox(width: spacing),
          Expanded(
            child: _buildTile(
              context,
              index: 1,
              child: AspectRatio(
                aspectRatio: 1.0,
                child: AppMediaImage(
                  path: media[1].path,
                  isAsset: media[1].isAsset,
                  documentsDir: documentsDir,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final columns = media.length == 4 ? 2 : 3;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: media.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: 1.0,
      ),
      itemBuilder: (context, index) => _buildTile(
        context,
        index: index,
        child: AppMediaImage(
          path: media[index].path,
          isAsset: media[index].isAsset,
          documentsDir: documentsDir,
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required int index,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: () => PhotoGalleryPage.open(
        context,
        media: media,
        initialIndex: index,
        documentsDir: documentsDir,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: child,
      ),
    );
  }
}
