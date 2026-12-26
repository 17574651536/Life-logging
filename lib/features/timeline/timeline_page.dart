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
import '../detail/entry_detail_page.dart';

/// 中屏：拾光流 · 碎碎念（搜索 + 分类筛选 + 时间轴回忆）
class TimelinePage extends ConsumerStatefulWidget {
  const TimelinePage({super.key});

  @override
  ConsumerState<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends ConsumerState<TimelinePage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(entriesProvider);
    final selectedCat = ref.watch(timelineCategoryProvider);
    final options = ref.watch(customOptionsProvider);
    final filterCategories = [JournalCategories.all, ...options.categories];
    final query = ref.watch(timelineSearchProvider).trim().toLowerCase();
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: '返回时光流',
          onPressed: () =>
              ref.read(isTimelineViewProvider.notifier).setTimeline(false),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
        ),
        title: const Text('拾光流 · 碎碎念'),
      ),
      body: Column(
        children: [
          // 搜索框
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.inputSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) =>
                    ref.read(timelineSearchProvider.notifier).updateQuery(v),
                style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(left: 12, right: 6),
                    child: AppSvgIcon(
                      'search',
                      size: 17,
                      color: AppColors.textMuted,
                    ),
                  ),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 36, minHeight: 20),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          icon: const AppSvgIcon(
                            'close',
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            ref
                                .read(timelineSearchProvider.notifier)
                                .updateQuery('');
                          },
                        ),
                  hintText: '搜索',
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),

          // 分类筛选胶囊（自动同步自定义分类）
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filterCategories.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = filterCategories[index];
                final active = selectedCat == cat;
                return GestureDetector(
                  onTap: () =>
                      ref.read(timelineCategoryProvider.notifier).select(cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active ? AppColors.primary : AppColors.border,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: active ? Colors.white : AppColors.textSecondary,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // 时间轴列表
          Expanded(
            child: entriesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (err, _) => Center(
                child: Text('加载失败：$err', style: AppTextStyles.caption),
              ),
              data: (entries) {
                final filtered = entries.where((e) {
                  if (selectedCat != JournalCategories.all &&
                      e.categoryLabel != selectedCat) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  final haystack = [
                    e.content,
                    e.mood ?? '',
                    e.locationName ?? '',
                    e.musicTitle ?? '',
                    e.musicArtist ?? '',
                    ...e.tags,
                  ].join(' ').toLowerCase();
                  return haystack.contains(query);
                }).toList();

                // 将「那年今日」置顶显示，与参考图保持一致
                filtered.sort((a, b) {
                  final aMem = a.isMemoryHighlight ||
                      DateFormatter.onThisDayLabel(a.recordedAt) != null;
                  final bMem = b.isMemoryHighlight ||
                      DateFormatter.onThisDayLabel(b.recordedAt) != null;
                  if (aMem && !bMem) return -1;
                  if (!aMem && bMem) return 1;
                  return b.recordedAt.compareTo(a.recordedAt);
                });

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      '没有找到匹配的碎碎念，换个关键词试试吧',
                      style: AppTextStyles.caption,
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 16, 28),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    final isFirst = index == 0;
                    final isLast = index == filtered.length - 1;
                    final memoryTitle =
                        DateFormatter.onThisDayLabel(entry.recordedAt) ??
                            (entry.isMemoryHighlight
                                ? '时光回顾 · 1年前的今天'
                                : null);

                    return _TimelineEntryRow(
                      entry: entry,
                      memoryTitle: memoryTitle,
                      documentsDir: docsDir,
                      isFirst: isFirst,
                      isLast: isLast,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntryRow extends StatelessWidget {
  const _TimelineEntryRow({
    required this.entry,
    required this.memoryTitle,
    required this.documentsDir,
    required this.isFirst,
    required this.isLast,
  });

  final JournalEntry entry;
  final String? memoryTitle;
  final String documentsDir;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 左侧竖向时间轴连线 + 圆环节点
          SizedBox(
            width: 24,
            child: CustomPaint(
              painter: _TimelineNodePainter(
                isFirst: isFirst,
                isLast: isLast,
                highlight: memoryTitle != null,
              ),
            ),
          ),
          const SizedBox(width: 4),
          // 右侧卡片内容
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SoftCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                onTap: () => EntryDetailPage.open(context, entry.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            memoryTitle ??
                                DateFormatter.timelineDateHeader(
                                  entry.recordedAt,
                                ),
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 14.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (memoryTitle == null &&
                            entry.weather != null &&
                            entry.weather!.isNotEmpty)
                          ChipPill(
                            label: entry.weather!,
                            leading: const AppSvgIcon(
                              'weather_sun',
                              size: 13,
                              color: AppColors.weatherSun,
                            ),
                            backgroundColor: AppColors.weatherChipBg,
                            textColor: AppColors.textSecondary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            fontSize: 11.5,
                          ),
                      ],
                    ),
                    if (memoryTitle != null) ...[
                      const SizedBox(height: 10),
                      if (entry.media.isNotEmpty)
                        AdaptivePhotoGrid(
                          media: entry.media,
                          documentsDir: documentsDir,
                          borderRadius: 12,
                          singleAspectRatio: 16 / 8.8,
                        ),
                      const SizedBox(height: 10),
                      Text(entry.content, style: AppTextStyles.body),
                    ] else ...[
                      const SizedBox(height: 6),
                      Text(entry.content, style: AppTextStyles.body),
                      if (entry.media.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        AdaptivePhotoGrid(
                          media: entry.media,
                          documentsDir: documentsDir,
                          borderRadius: 10,
                          spacing: 7,
                        ),
                      ],
                    ],
                    if (entry.musicDisplay != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tagBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppSvgIcon(
                              'music',
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                entry.musicDisplay!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineNodePainter extends CustomPainter {
  _TimelineNodePainter({
    required this.isFirst,
    required this.isLast,
    required this.highlight,
  });

  final bool isFirst;
  final bool isLast;
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const nodeY = 20.0;
    const radius = 5.0;

    final linePaint = Paint()
      ..color = AppColors.timelineLine
      ..strokeWidth = 1.6;

    if (!isFirst) {
      canvas.drawLine(Offset(cx, 0), Offset(cx, nodeY - radius - 1), linePaint);
    }
    if (!isLast) {
      canvas.drawLine(
        Offset(cx, nodeY + radius + 1),
        Offset(cx, size.height),
        linePaint,
      );
    }

    final fillPaint = Paint()..color = AppColors.background;
    final strokePaint = Paint()
      ..color = highlight ? AppColors.primary : AppColors.timelineNode
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlight ? 2.0 : 1.6;

    canvas.drawCircle(Offset(cx, nodeY), radius, fillPaint);
    canvas.drawCircle(Offset(cx, nodeY), radius, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _TimelineNodePainter oldDelegate) =>
      oldDelegate.isFirst != isFirst ||
      oldDelegate.isLast != isLast ||
      oldDelegate.highlight != highlight;
}
