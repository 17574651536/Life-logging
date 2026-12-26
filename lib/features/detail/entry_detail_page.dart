import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/models/journal_models.dart';
import '../../core/providers/journal_providers.dart';
import '../../core/utils/date_formatter.dart';
import '../../shared/widgets/adaptive_photo_grid.dart';
import '../../shared/widgets/chip_pill.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/svg_icon.dart';
import '../composer/composer_page.dart';

/// 记录详情页：查看完整图文、珍藏/私密切换、编辑、删除与追加个人备注
class EntryDetailPage extends ConsumerStatefulWidget {
  const EntryDetailPage({
    super.key,
    required this.entryId,
  });

  final int entryId;

  static Future<void> open(BuildContext context, int entryId) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (context) => EntryDetailPage(entryId: entryId),
      ),
    );
  }

  @override
  ConsumerState<EntryDetailPage> createState() => _EntryDetailPageState();
}

class _EntryDetailPageState extends ConsumerState<EntryDetailPage> {
  final _noteCtrl = TextEditingController();
  bool _submittingNote = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitNote(int entryId) async {
    final text = _noteCtrl.text.trim();
    if (text.isEmpty || _submittingNote) return;
    setState(() => _submittingNote = true);
    try {
      await ref.read(entriesProvider.notifier).appendNote(entryId, text);
      _noteCtrl.clear();
      if (mounted) FocusScope.of(context).unfocus();
    } finally {
      if (mounted) setState(() => _submittingNote = false);
    }
  }

  Future<void> _confirmDelete(JournalEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('删除这条记录？', style: AppTextStyles.cardTitle),
        content: const Text(
          '删除后将从本地记录中永久移除，无法恢复。',
          style: AppTextStyles.caption,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.heart),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(entriesProvider.notifier).deleteEntry(entry.id);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除这条记录')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(entriesProvider);
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';

    final entry = entriesAsync.asData?.value
        .where((e) => e.id == widget.entryId)
        .firstOrNull;

    if (entry == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('记录详情')),
        body: const Center(
          child: Text('未找到这条记录', style: AppTextStyles.caption),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('记录详情'),
        actions: [
          TextButton(
            onPressed: () => ComposerPage.open(context, initialEntry: entry),
            child: const Text(
              '编辑',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: '删除',
            onPressed: () => _confirmDelete(entry),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.textSecondary,
              size: 21,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              children: [
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 日期与分类/天气
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormatter.fullDetailTime(entry.recordedAt),
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (entry.weather != null && entry.weather!.isNotEmpty)
                            ChipPill(
                              label: entry.weather!,
                              leading: const AppSvgIcon(
                                'weather_sun',
                                size: 13,
                                color: AppColors.weatherSun,
                              ),
                              backgroundColor: AppColors.weatherChipBg,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              fontSize: 11.5,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 正文
                      Text(
                        entry.content,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 15.5,
                          height: 1.65,
                        ),
                      ),

                      // 图片网格
                      if (entry.media.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        AdaptivePhotoGrid(
                          media: entry.media,
                          documentsDir: docsDir,
                          borderRadius: 12,
                          spacing: 7,
                        ),
                      ],

                      // 音乐胶囊
                      if (entry.musicDisplay != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tagBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryTint,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: AppSvgIcon(
                                    'music',
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  entry.musicDisplay!,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // 元数据胶囊（分类 / 位置 / 心情 / 标签）
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChipPill(
                            label: entry.categoryLabel,
                            backgroundColor: AppColors.primaryTint,
                            textColor: AppColors.primaryPressed,
                            fontSize: 12,
                          ),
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
                              fontSize: 12,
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
                              fontSize: 12,
                            ),
                          ...entry.tags.map(
                            (tag) => ChipPill(
                              label: '#$tag',
                              backgroundColor: AppColors.tagBg,
                              textColor: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                      const Divider(height: 1, color: AppColors.divider),
                      const SizedBox(height: 12),

                      // 珍藏 & 私密快捷切换
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => ref
                                .read(entriesProvider.notifier)
                                .toggleFavorite(entry),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: entry.isFavorite
                                    ? AppColors.heart.withValues(alpha: 0.1)
                                    : AppColors.tagBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppSvgIcon(
                                    entry.isFavorite ? 'heart_filled' : 'heart',
                                    size: 16,
                                    color: entry.isFavorite
                                        ? AppColors.heart
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    entry.isFavorite ? '已珍藏' : '珍藏',
                                    style: AppTextStyles.caption.copyWith(
                                      color: entry.isFavorite
                                          ? AppColors.heart
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () => ref
                                .read(entriesProvider.notifier)
                                .togglePrivate(entry),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: entry.isPrivate
                                    ? AppColors.primaryTint
                                    : AppColors.tagBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppSvgIcon(
                                    'lock',
                                    size: 15,
                                    color: entry.isPrivate
                                        ? AppColors.primaryPressed
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    entry.isPrivate ? '私密锁定' : '设为私密',
                                    style: AppTextStyles.caption.copyWith(
                                      color: entry.isPrivate
                                          ? AppColors.primaryPressed
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 个人备注 / 事后回音
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const AppSvgIcon(
                            'comment',
                            size: 17,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '个人备注 · ${entry.notes.length}',
                            style: AppTextStyles.cardTitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (entry.notes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '还没有追加备注，在下方写下此刻回看的新感受吧～',
                            style: AppTextStyles.caption,
                          ),
                        )
                      else
                        ...entry.notes.map(
                          (note) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(note.content, style: AppTextStyles.body),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormatter.relativeStreamTime(
                                    note.createdAt,
                                  ),
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 底部备注输入栏
          Container(
            padding: EdgeInsets.fromLTRB(
              14,
              10,
              14,
              MediaQuery.paddingOf(context).bottom + 10,
            ),
            decoration: const BoxDecoration(
              color: AppColors.navBarSurface,
              border: Border(
                top: BorderSide(color: AppColors.divider, width: 0.7),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitNote(entry.id),
                    decoration: InputDecoration(
                      hintText: '写一条事后回音...',
                      hintStyle: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13.5,
                      ),
                      filled: true,
                      fillColor: AppColors.inputSurface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                  ),
                  onPressed: _submittingNote ? null : () => _submitNote(entry.id),
                  child: const Text('记录'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
