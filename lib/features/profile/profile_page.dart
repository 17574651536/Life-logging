import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/backup/backup_service.dart';
import '../../core/media/media_storage.dart';
import '../../core/models/journal_models.dart';
import '../../core/providers/journal_providers.dart';
import '../../core/utils/date_formatter.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/chip_pill.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/svg_icon.dart';
import '../detail/entry_detail_page.dart';

/// Tab 4：我的（个人名片、数据统计、标签合集、完整备份导出与导入、隐私说明）
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final options = ref.watch(customOptionsProvider);
    final entries = ref.watch(entriesProvider).asData?.value ?? const [];
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';

    final favEntries = entries.where((e) => e.isFavorite).toList();
    final privateEntries = entries.where((e) => e.isPrivate).toList();

    final tagCounts = <String, int>{};
    for (final e in entries) {
      for (final tag in e.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          // 个人名片卡片
          SoftCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 18,
            onTap: () => _showEditProfileDialog(context, ref, profile),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _pickAvatar(ref),
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryTint,
                        width: 2.5,
                      ),
                    ),
                    child: ClipOval(
                      child: AppMediaImage(
                        path: profile.avatarPath,
                        isAsset: profile.avatarIsAsset,
                        documentsDir: docsDir,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.nickname, style: AppTextStyles.profileName),
                      const SizedBox(height: 4),
                      Text(profile.bio, style: AppTextStyles.profileBio),
                    ],
                  ),
                ),
                const AppSvgIcon(
                  'chevron_right',
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 三列统计
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 16),
            borderRadius: 18,
            child: Row(
              children: [
                _StatButton(
                  value: '${entries.length}',
                  label: '全部记录',
                  onTap: () => _showFilteredSheet(
                    context,
                    title: '全部记录',
                    items: entries,
                  ),
                ),
                _vDivider(),
                _StatButton(
                  value: '${favEntries.length}',
                  label: '珍藏时刻',
                  valueColor: AppColors.heart,
                  onTap: () => _showFilteredSheet(
                    context,
                    title: '珍藏时刻',
                    items: favEntries,
                  ),
                ),
                _vDivider(),
                _StatButton(
                  value: '${privateEntries.length}',
                  label: '私密日记',
                  onTap: () => _showFilteredSheet(
                    context,
                    title: '私密日记',
                    items: privateEntries,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 功能列表
          SoftCard(
            padding: EdgeInsets.zero,
            borderRadius: 18,
            child: Column(
              children: [
                _MenuRow(
                  icon: 'tag',
                  title: '标签合集',
                  subtitle: '${tagCounts.length} 个标签',
                  onTap: () => _showTagsSheet(context, tagCounts),
                ),
                const Divider(indent: 50, height: 1),
                _MenuRow(
                  icon: 'feed_view',
                  title: '导出完整备份（含照片）',
                  subtitle: '支持换机分享',
                  onTap: () => _exportBackup(context, profile, options, entries),
                ),
                const Divider(indent: 50, height: 1),
                _MenuRow(
                  icon: 'timeline_view',
                  title: '导入本地备份',
                  subtitle: '按记录去重合并',
                  onTap: () => _importBackup(context, ref),
                ),
                const Divider(indent: 50, height: 1),
                _MenuRow(
                  icon: 'lock',
                  title: '隐私与存储说明',
                  subtitle: '100% 本地存储',
                  onTap: () => _showPrivacyDialog(context),
                ),
                const Divider(indent: 50, height: 1),
                _MenuRow(
                  icon: 'tab_home',
                  title: '关于拾光记',
                  subtitle: 'v1.0.0',
                  onTap: () => _showAboutDialog(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(width: 1, height: 28, color: AppColors.divider);

  Future<void> _pickAvatar(WidgetRef ref) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final saved = await MediaStorage.saveCompressedImage(file.path);
    await ref
        .read(profileProvider.notifier)
        .updateProfile(avatarPath: saved, avatarIsAsset: false);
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

  void _showFilteredSheet(
    BuildContext context, {
    required String title,
    required List<JournalEntry> items,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$title（${items.length}）', style: AppTextStyles.cardTitle),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text('暂时还没有相关记录', style: AppTextStyles.caption),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = items[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            entry.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body,
                          ),
                          subtitle: Text(
                            DateFormatter.relativeStreamTime(entry.recordedAt),
                            style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                          ),
                          trailing: const AppSvgIcon(
                            'chevron_right',
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            EntryDetailPage.open(context, entry.id);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTagsSheet(BuildContext context, Map<String, int> tagCounts) {
    final sorted = tagCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('标签合集（${sorted.length}）', style: AppTextStyles.cardTitle),
              const SizedBox(height: 14),
              if (sorted.isEmpty)
                const Text('还没有使用过标签', style: AppTextStyles.caption)
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: sorted
                      .map(
                        (e) => ChipPill(
                          label: '#${e.key} · ${e.value}',
                          backgroundColor: AppColors.primaryTint,
                          textColor: AppColors.primaryPressed,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportBackup(
    BuildContext context,
    ProfileSettings profile,
    CustomOptionsState options,
    List<JournalEntry> entries,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('正在打包记录与照片，请稍候...'),
        duration: Duration(seconds: 2),
      ),
    );

    try {
      final result = await BackupService.exportFullBackup(
        profile: profile,
        options: options,
        entries: entries,
      );

      // 直接唤起系统分享面板（iPhone 可存到「文件」/ AirDrop，安卓可发微信/存网盘）
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(result.file.path)],
            subject: '拾光记完整备份',
            text:
                '拾光记备份：共 ${result.entryCount} 条记录、${result.photoCount} 张本地照片',
          ),
        );
      } catch (_) {
        // 若系统分享不可用，回退弹窗展示本地路径
      }

      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('完整备份已生成', style: AppTextStyles.cardTitle),
          content: Text(
            '已打包 ${result.entryCount} 条记录、${result.photoCount} 张照片（含备注/标签/自定义选项）。\n\n'
            '本机保存位置：\n${result.file.path}',
            style: AppTextStyles.caption,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: result.file.path));
                Navigator.pop(ctx);
                messenger.showSnackBar(
                  const SnackBar(content: Text('已复制备份文件路径')),
                );
              },
              child: const Text('复制路径'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('知道了'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('导出失败：$e')),
      );
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.any,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final parsed = BackupService.parseBackupBytes(bytes);

      if (!context.mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('确认导入备份？', style: AppTextStyles.cardTitle),
          content: Text(
            '检测到以下内容：\n'
            '• 记录：${parsed.entryCount} 条\n'
            '• 内嵌照片：${parsed.photoCount} 张\n'
            '• 自定义选项：${parsed.customOptionCount} 项\n'
            '${parsed.exportedAt == null ? '' : '• 备份时间：${DateFormatter.fullDetailTime(parsed.exportedAt!)}\n'}'
            '\n导入时将按记录 ID 自动去重合并，不会删除你当前的已有记录。',
            style: AppTextStyles.body.copyWith(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                '取消',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认导入'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      messenger.showSnackBar(
        const SnackBar(
          content: Text('正在导入记录与照片...'),
          duration: Duration(seconds: 2),
        ),
      );

      final db = await ref.read(journalDatabaseProvider.future);
      final res = await BackupService.importBackup(
        backup: parsed,
        db: db,
        onRestoreProfile: ({
          String? nickname,
          String? bio,
          String? avatarPath,
          bool? avatarIsAsset,
          String? coverPath,
          bool? coverIsAsset,
          bool? coverContain,
          double? coverAlignY,
        }) =>
            ref.read(profileProvider.notifier).updateProfile(
                  nickname: nickname,
                  bio: bio,
                  avatarPath: avatarPath,
                  avatarIsAsset: avatarIsAsset,
                  coverPath: coverPath,
                  coverIsAsset: coverIsAsset,
                  coverContain: coverContain,
                  coverAlignY: coverAlignY,
                ),
        onMergeOptions: (opts) async {
          final notifier = ref.read(customOptionsProvider.notifier);
          if (opts['moods'] is List) {
            for (final v in opts['moods'] as List) {
              if (v is String) await notifier.addMood(v);
            }
          }
          if (opts['categories'] is List) {
            for (final v in opts['categories'] as List) {
              if (v is String) await notifier.addCategory(v);
            }
          }
          if (opts['weathers'] is List) {
            for (final v in opts['weathers'] as List) {
              if (v is String) await notifier.addWeather(v);
            }
          }
          if (opts['tags'] is List) {
            for (final v in opts['tags'] as List) {
              if (v is String) await notifier.addTag(v);
            }
          }
          if (opts['locations'] is List) {
            for (final v in opts['locations'] as List) {
              if (v is String) await notifier.addLocation(v);
            }
          }
          if (opts['last_location'] is String) {
            await notifier.setLastLocation(opts['last_location'] as String);
          }
        },
      );

      await ref.read(entriesProvider.notifier).refresh();

      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '导入完成：新增 ${res.importedEntries} 条记录、${res.restoredPhotos} 张照片'
            '${res.skippedDuplicates > 0 ? '（跳过 ${res.skippedDuplicates} 条重复）' : ''}',
          ),
        ),
      );
    } on FormatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('备份格式有误：${e.message}')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('导入失败：$e')));
    }
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('隐私与存储说明', style: AppTextStyles.cardTitle),
        content: const Text(
          '「拾光记」采用纯个人 Local-First 本地优先架构：\n\n'
          '• 所有日记正文、个人备注、标签均保存在本机 SQLite 数据库中；\n'
          '• 添加的照片经过压缩后存放在 App 私有目录，不会上传任何第三方服务器；\n'
          '• 换机时可通过「导出完整备份 → 导入本地备份」离线迁移全部文字与照片。',
          style: AppTextStyles.body,
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('安心使用'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('关于拾光记', style: AppTextStyles.cardTitle),
        content: const Text(
          '拾光记 · 个人生活记录 App\n'
          '版本：1.0.0\n'
          '收集生活的细碎美好，留存只属于自己的温暖时光。',
          style: AppTextStyles.body,
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

class _StatButton extends StatelessWidget {
  const _StatButton({
    required this.value,
    required this.label,
    required this.onTap,
    this.valueColor = AppColors.textPrimary,
  });

  final String value;
  final String label;
  final VoidCallback onTap;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            AppSvgIcon(icon, size: 19, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              subtitle,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 4),
            const AppSvgIcon(
              'chevron_right',
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
