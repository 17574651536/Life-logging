import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/media/media_storage.dart';
import '../../core/models/journal_models.dart';
import '../../core/providers/journal_providers.dart';
import '../../core/utils/date_formatter.dart';
import '../../shared/widgets/adaptive_photo_grid.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/chip_pill.dart';
import '../../shared/widgets/svg_icon.dart';
import '../detail/entry_detail_page.dart';

/// 左屏：时光流（首页动态流）
class StreamPage extends ConsumerWidget {
  const StreamPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final entriesAsync = ref.watch(entriesProvider);
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('时光流'),
        actions: [
          IconButton(
            tooltip: '切换时间轴',
            onPressed: () =>
                ref.read(isTimelineViewProvider.notifier).setTimeline(true),
            icon: const AppSvgIcon(
              'search',
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('加载失败：$err', style: AppTextStyles.caption),
          ),
        ),
        data: (entries) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.read(entriesProvider.notifier).refresh(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _ProfileHeader(
                    profile: profile,
                    documentsDir: docsDir,
                    onPickCover: () => _openCoverSheet(context, ref, profile, docsDir),
                    onPickAvatar: () => _pickProfileImage(ref, isCover: false),
                    onEditBio: () => _showEditProfileDialog(context, ref, profile),
                  ),
                ),
                if (entries.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        '点击底部「+」记录你的第一个美好时刻 ✨',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  )
                else
                  SliverList.separated(
                    itemCount: entries.length,
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      thickness: 0.7,
                      color: AppColors.divider,
                    ),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return _StreamEntryTile(
                        entry: entry,
                        profile: profile,
                        documentsDir: docsDir,
                      );
                    },
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickProfileImage(WidgetRef ref, {required bool isCover}) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final saved = await MediaStorage.saveCompressedImage(file.path);
    if (isCover) {
      await ref
          .read(profileProvider.notifier)
          .updateProfile(coverPath: saved, coverIsAsset: false);
    } else {
      await ref
          .read(profileProvider.notifier)
          .updateProfile(avatarPath: saved, avatarIsAsset: false);
    }
  }

  Future<void> _openCoverSheet(
    BuildContext context,
    WidgetRef ref,
    ProfileSettings profile,
    String docsDir,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CoverSettingsSheet(
        documentsDir: docsDir,
        onPickNewImage: () async {
          Navigator.pop(ctx);
          await _pickProfileImage(ref, isCover: true);
        },
      ),
    );
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    ProfileSettings profile,
  ) async {
    final res = await showEditProfileDialog(
      context,
      initialNickname: profile.nickname,
      initialBio: profile.bio,
    );
    if (res != null) {
      await ref.read(profileProvider.notifier).updateProfile(
            nickname: res.$1.isEmpty ? profile.nickname : res.$1,
            bio: res.$2,
          );
    }
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.profile,
    required this.documentsDir,
    required this.onPickCover,
    required this.onPickAvatar,
    required this.onEditBio,
  });

  final ProfileSettings profile;
  final String documentsDir;
  final VoidCallback onPickCover;
  final VoidCallback onPickAvatar;
  final VoidCallback onEditBio;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: onPickCover,
                child: Container(
                  height: 196,
                  width: double.infinity,
                  color: AppColors.headerSurface,
                  child: AppMediaImage(
                    path: profile.coverPath,
                    isAsset: profile.coverIsAsset,
                    documentsDir: documentsDir,
                    fit: profile.coverContain ? BoxFit.contain : BoxFit.cover,
                    alignment: Alignment(0, profile.coverAlignY),
                  ),
                ),
              ),
              Positioned(
                right: 18,
                bottom: -30,
                child: GestureDetector(
                  onTap: onPickAvatar,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadowWarm.withValues(alpha: 0.14),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: AppMediaImage(
                        path: profile.avatarPath,
                        isAsset: profile.avatarIsAsset,
                        documentsDir: documentsDir,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 100, 16),
            child: GestureDetector(
              onTap: onEditBio,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.nickname, style: AppTextStyles.profileName),
                  const SizedBox(height: 3),
                  Text(profile.bio, style: AppTextStyles.profileBio),
                ],
              ),
            ),
          ),
          const Divider(height: 1, thickness: 0.7, color: AppColors.divider),
        ],
      ),
    );
  }
}

class _StreamEntryTile extends ConsumerWidget {
  const _StreamEntryTile({
    required this.entry,
    required this.profile,
    required this.documentsDir,
  });

  final JournalEntry entry;
  final ProfileSettings profile;
  final String documentsDir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => EntryDetailPage.open(context, entry.id),
      child: Container(
        color: AppColors.card,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 13),
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(
            child: SizedBox(
              width: 36,
              height: 36,
              child: AppMediaImage(
                path: profile.avatarPath,
                isAsset: profile.avatarIsAsset,
                documentsDir: documentsDir,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormatter.relativeStreamTime(entry.recordedAt),
                  style: AppTextStyles.timestamp,
                ),
                const SizedBox(height: 4),
                Text(entry.content, style: AppTextStyles.body),
                if (entry.media.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  AdaptivePhotoGrid(
                    media: entry.media,
                    documentsDir: documentsDir,
                    borderRadius: 10,
                    spacing: 6,
                  ),
                ],
                if ((entry.locationName != null &&
                        entry.locationName!.trim().isNotEmpty &&
                        entry.locationName != '无') ||
                    (entry.mood != null && entry.mood!.isNotEmpty)) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (entry.locationName != null &&
                          entry.locationName!.trim().isNotEmpty &&
                          entry.locationName != '无')
                        ChipPill(
                          label: entry.locationName!,
                          leading: const AppSvgIcon(
                            'location',
                            size: 13,
                            color: AppColors.locationPin,
                          ),
                          backgroundColor: AppColors.tagBg,
                          textColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          fontSize: 11.5,
                        ),
                      if (entry.mood != null && entry.mood!.isNotEmpty)
                        ChipPill(
                          label: entry.mood!,
                          leading: const AppSvgIcon(
                            'mood',
                            size: 13,
                            color: AppColors.primary,
                          ),
                          backgroundColor: AppColors.moodChipBg,
                          textColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          fontSize: 11.5,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => ref
                          .read(entriesProvider.notifier)
                          .toggleFavorite(entry),
                      child: Row(
                        children: [
                          AppSvgIcon(
                            entry.isFavorite ? 'heart_filled' : 'heart',
                            size: 16,
                            color: entry.isFavorite
                                ? AppColors.heart
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            entry.isFavorite ? '已珍藏' : '珍藏',
                            style: AppTextStyles.caption.copyWith(
                              color: entry.isFavorite
                                  ? AppColors.heart
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    GestureDetector(
                      onTap: () => _showNotesSheet(context, ref, entry),
                      child: Row(
                        children: [
                          const AppSvgIcon(
                            'comment',
                            size: 15.5,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            entry.notes.isEmpty
                                ? '备注'
                                : '${entry.notes.length}',
                            style: AppTextStyles.caption
                                .copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (entry.isPrivate)
                      Row(
                        children: [
                          const AppSvgIcon(
                            'lock',
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '仅自己可见',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _showNotesSheet(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
  ) {
    return showQuickNoteSheet(
      context,
      entry: entry,
      onSubmit: (text) =>
          ref.read(entriesProvider.notifier).appendNote(entry.id, text),
    );
  }
}

/// 封面设置底部弹窗：更换图片、切换「铺满 / 完整显示」、上下取景滑条实时预览
class _CoverSettingsSheet extends ConsumerWidget {
  const _CoverSettingsSheet({
    required this.documentsDir,
    required this.onPickNewImage,
  });

  final String documentsDir;
  final VoidCallback onPickNewImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('调整背景封面', style: AppTextStyles.cardTitle),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    '完成',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // 实时预览
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 140,
                width: double.infinity,
                color: AppColors.headerSurface,
                child: AppMediaImage(
                  path: profile.coverPath,
                  isAsset: profile.coverIsAsset,
                  documentsDir: documentsDir,
                  fit: profile.coverContain ? BoxFit.contain : BoxFit.cover,
                  alignment: Alignment(0, profile.coverAlignY),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text('显示模式', style: AppTextStyles.caption),
                const SizedBox(width: 12),
                ChipPill(
                  label: '铺满裁剪',
                  backgroundColor: !profile.coverContain
                      ? AppColors.primary
                      : AppColors.tagBg,
                  textColor: !profile.coverContain
                      ? Colors.white
                      : AppColors.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  onTap: () => notifier.updateProfile(coverContain: false),
                ),
                const SizedBox(width: 8),
                ChipPill(
                  label: '完整显示（不遮挡）',
                  backgroundColor: profile.coverContain
                      ? AppColors.primary
                      : AppColors.tagBg,
                  textColor: profile.coverContain
                      ? Colors.white
                      : AppColors.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  onTap: () => notifier.updateProfile(coverContain: true),
                ),
              ],
            ),
            if (!profile.coverContain) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('上下位置', style: AppTextStyles.caption),
                  Expanded(
                    child: Slider(
                      value: profile.coverAlignY,
                      min: -1.0,
                      max: 1.0,
                      activeColor: AppColors.primary,
                      inactiveColor: AppColors.border,
                      onChanged: (v) =>
                          notifier.updateProfile(coverAlignY: v),
                    ),
                  ),
                  Text(
                    profile.coverAlignY < -0.3
                        ? '偏上'
                        : profile.coverAlignY > 0.3
                            ? '偏下'
                            : '居中',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: onPickNewImage,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('从相册更换背景图'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
