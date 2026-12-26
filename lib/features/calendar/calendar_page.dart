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
import '../detail/entry_detail_page.dart';

/// Tab 2：日历（月历打卡圆点 + 当日碎碎念回顾）
class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  static const _weekLabels = ['一', '二', '三', '四', '五', '六', '日'];

  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _jumpToday() {
    final now = DateTime.now();
    setState(() {
      _visibleMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(entriesProvider);
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('日历'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: ChipPill(
                label: '今天',
                backgroundColor: AppColors.primaryTint,
                textColor: AppColors.primaryPressed,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                fontSize: 12,
                onTap: _jumpToday,
              ),
            ),
          ),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Text('加载失败：$err', style: AppTextStyles.caption),
        ),
        data: (entries) {
          // 统计本月与按天分组
          final byDayKey = <int, List<JournalEntry>>{};
          var monthCount = 0;
          var monthFavCount = 0;
          final activeDaysInMonth = <int>{};

          for (final e in entries) {
            final key = e.recordedAt.year * 10000 +
                e.recordedAt.month * 100 +
                e.recordedAt.day;
            byDayKey.putIfAbsent(key, () => []).add(e);

            if (e.recordedAt.year == _visibleMonth.year &&
                e.recordedAt.month == _visibleMonth.month) {
              monthCount++;
              if (e.isFavorite) monthFavCount++;
              activeDaysInMonth.add(e.recordedAt.day);
            }
          }

          final selectedKey = _selectedDate.year * 10000 +
              _selectedDate.month * 100 +
              _selectedDate.day;
          final selectedEntries = byDayKey[selectedKey] ?? const [];

          final daysInMonth =
              DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
          final firstWeekdayOffset =
              DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday - 1;
          final totalCells =
              ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              // 月历卡片
              SoftCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                borderRadius: 18,
                child: Column(
                  children: [
                    // 月份切换条
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => _shiftMonth(-1),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          DateFormatter.yearMonthHeader(_visibleMonth),
                          style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
                        ),
                        IconButton(
                          onPressed: () => _shiftMonth(1),
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // 星期栏
                    Row(
                      children: _weekLabels
                          .map(
                            (w) => Expanded(
                              child: Center(
                                child: Text(
                                  w,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    // 日期网格
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalCells,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 2,
                        childAspectRatio: 1.0,
                      ),
                      itemBuilder: (context, index) {
                        final dayNum = index - firstWeekdayOffset + 1;
                        if (dayNum < 1 || dayNum > daysInMonth) {
                          return const SizedBox.shrink();
                        }
                        final cellDate = DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month,
                          dayNum,
                        );
                        final isSelected =
                            DateFormatter.isSameDay(cellDate, _selectedDate);
                        final isToday = DateFormatter.isSameDay(cellDate, now);
                        final cellKey = cellDate.year * 10000 +
                            cellDate.month * 100 +
                            cellDate.day;
                        final cellEntries = byDayKey[cellKey] ?? const [];
                        final hasEntries = cellEntries.isNotEmpty;
                        final hasFavorite =
                            cellEntries.any((e) => e.isFavorite);

                        return GestureDetector(
                          onTap: () => setState(() => _selectedDate = cellDate),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.transparent,
                                  border: !isSelected && isToday
                                      ? Border.all(
                                          color: AppColors.primaryLight,
                                          width: 1.4,
                                        )
                                      : null,
                                ),
                                child: Center(
                                  child: Text(
                                    '$dayNum',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: isSelected ||
                                              isToday ||
                                              hasEntries
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: isSelected
                                          ? Colors.white
                                          : isToday
                                              ? AppColors.primaryPressed
                                              : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              SizedBox(
                                height: 5,
                                child: hasEntries
                                    ? Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isSelected
                                              ? AppColors.primary
                                              : hasFavorite
                                                  ? AppColors.heart
                                                  : AppColors.primaryLight,
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 月度统计条
              SoftCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                borderRadius: 16,
                child: Row(
                  children: [
                    _MonthStatItem(label: '本月记录', value: '$monthCount 篇'),
                    _statDivider(),
                    _MonthStatItem(label: '记录天数', value: '${activeDaysInMonth.length} 天'),
                    _statDivider(),
                    _MonthStatItem(label: '珍藏时刻', value: '$monthFavCount 篇'),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 选中日期标题
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Text(
                      DateFormatter.timelineDateHeader(_selectedDate),
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 15.5),
                    ),
                    const Spacer(),
                    Text(
                      selectedEntries.isEmpty
                          ? '暂无记录'
                          : '${selectedEntries.length} 篇',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              if (selectedEntries.isEmpty)
                SoftCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 28,
                  ),
                  borderRadius: 16,
                  child: Column(
                    children: [
                      const Text(
                        '这一天还没有写下碎碎念',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryTint,
                          foregroundColor: AppColors.primaryPressed,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () => ComposerPage.open(context),
                        child: const Text('记录此刻'),
                      ),
                    ],
                  ),
                )
              else
                ...selectedEntries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SoftCard(
                      padding: const EdgeInsets.all(14),
                      borderRadius: 16,
                      onTap: () => EntryDetailPage.open(context, entry.id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${DateFormatter.twoDigits(entry.recordedAt.hour)}:${DateFormatter.twoDigits(entry.recordedAt.minute)}',
                                style: AppTextStyles.timestamp,
                              ),
                              const SizedBox(width: 8),
                              ChipPill(
                                label: entry.categoryLabel,
                                backgroundColor: AppColors.primaryTint,
                                textColor: AppColors.primaryPressed,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                fontSize: 11,
                              ),
                              const Spacer(),
                              if (entry.weather != null &&
                                  entry.weather!.isNotEmpty)
                                ChipPill(
                                  label: entry.weather!,
                                  leading: const AppSvgIcon(
                                    'weather_sun',
                                    size: 12,
                                    color: AppColors.weatherSun,
                                  ),
                                  backgroundColor: AppColors.weatherChipBg,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  fontSize: 11,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(entry.content, style: AppTextStyles.body),
                          if (entry.media.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            AdaptivePhotoGrid(
                              media: entry.media,
                              documentsDir: docsDir,
                              borderRadius: 10,
                              spacing: 6,
                            ),
                          ],
                          if (entry.locationName != null ||
                              entry.mood != null) ...[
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
                                      size: 12.5,
                                      color: AppColors.locationPin,
                                    ),
                                    backgroundColor: AppColors.tagBg,
                                    fontSize: 11.5,
                                  ),
                                if (entry.mood != null &&
                                    entry.mood!.isNotEmpty)
                                  ChipPill(
                                    label: entry.mood!,
                                    leading: const AppSvgIcon(
                                      'mood',
                                      size: 12.5,
                                      color: AppColors.primary,
                                    ),
                                    backgroundColor: AppColors.moodChipBg,
                                    fontSize: 11.5,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _statDivider() => Container(
        width: 1,
        height: 24,
        color: AppColors.divider,
      );
}

class _MonthStatItem extends StatelessWidget {
  const _MonthStatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.cardTitle.copyWith(
              color: AppColors.primaryPressed,
              fontSize: 15.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 11.5,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
