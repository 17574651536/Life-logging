import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/models/journal_models.dart';
import '../../core/providers/journal_providers.dart';
import '../../core/utils/date_formatter.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/chip_pill.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/svg_icon.dart';
import '../detail/entry_detail_page.dart';

/// Tab 3：足迹（纯离线手账风足迹画布 + 地点聚合回顾）
class FootprintPage extends ConsumerStatefulWidget {
  const FootprintPage({super.key});

  @override
  ConsumerState<FootprintPage> createState() => _FootprintPageState();
}

class _FootprintPageState extends ConsumerState<FootprintPage> {
  String? _selectedLocation;

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(entriesProvider);
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('足迹')),
      body: entriesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Text('加载失败：$err', style: AppTextStyles.caption),
        ),
        data: (entries) {
          final byPlace = <String, List<JournalEntry>>{};
          var totalLocatedPhotos = 0;

          for (final e in entries) {
            final loc = e.locationName?.trim();
            if (loc == null || loc.isEmpty || loc == '无') continue;
            byPlace.putIfAbsent(loc, () => []).add(e);
            totalLocatedPhotos += e.media.length;
          }

          final places = byPlace.entries.toList()
            ..sort(
              (a, b) => b.value.first.recordedAt
                  .compareTo(a.value.first.recordedAt),
            );

          if (_selectedLocation != null && !byPlace.containsKey(_selectedLocation)) {
            _selectedLocation = null;
          }

          final visiblePlaces = _selectedLocation == null
              ? places
              : places.where((e) => e.key == _selectedLocation).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              // 顶部离线足迹地图画布卡片
              SoftCard(
                padding: EdgeInsets.zero,
                borderRadius: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(18),
                      ),
                      child: SizedBox(
                        height: 196,
                        width: double.infinity,
                        child: _FootprintMapCanvas(
                          placeNames: places.map((e) => e.key).toList(),
                          selectedPlace: _selectedLocation,
                          onSelectPlace: (place) {
                            setState(() {
                              _selectedLocation =
                                  _selectedLocation == place ? null : place;
                            });
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          const AppSvgIcon(
                            'tab_footprint',
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '已点亮 ${places.length} 个角落 · $totalLocatedPhotos 张影像',
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 14,
                            ),
                          ),
                          const Spacer(),
                          if (_selectedLocation != null)
                            ChipPill(
                              label: '查看全部',
                              backgroundColor: AppColors.primaryTint,
                              textColor: AppColors.primaryPressed,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              fontSize: 11.5,
                              onTap: () =>
                                  setState(() => _selectedLocation = null),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Text(
                      _selectedLocation ?? '去过的地方',
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 15.5),
                    ),
                    const Spacer(),
                    Text(
                      '离线手账视图',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              if (places.isEmpty)
                const SoftCard(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  borderRadius: 16,
                  child: Center(
                    child: Text(
                      '在发布记录时填写「位置」，这里就会为你点亮足迹 ✨',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...visiblePlaces.map((item) {
                  final placeName = item.key;
                  final placeEntries = item.value;
                  final photos =
                      placeEntries.expand((e) => e.media).take(6).toList();
                  final latest = placeEntries.first;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SoftCard(
                      padding: const EdgeInsets.all(14),
                      borderRadius: 16,
                      onTap: () => EntryDetailPage.open(context, latest.id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryTint,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: AppSvgIcon(
                                    'location',
                                    size: 16,
                                    color: AppColors.locationPin,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      placeName,
                                      style: AppTextStyles.cardTitle,
                                    ),
                                    Text(
                                      '${placeEntries.length} 条记录 · 最近 ${DateFormatter.relativeStreamTime(latest.recordedAt)}',
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 11.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const AppSvgIcon(
                                'chevron_right',
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            latest.content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body.copyWith(fontSize: 13.5),
                          ),
                          if (photos.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 76,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: photos.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(width: 7),
                                itemBuilder: (context, idx) {
                                  final m = photos[idx];
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                      width: 76,
                                      height: 76,
                                      child: AppMediaImage(
                                        path: m.path,
                                        isAsset: m.isAsset,
                                        documentsDir: docsDir,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

/// 暖米白手绘等高线风格离线足迹画布
class _FootprintMapCanvas extends StatelessWidget {
  const _FootprintMapCanvas({
    required this.placeNames,
    required this.selectedPlace,
    required this.onSelectPlace,
  });

  final List<String> placeNames;
  final String? selectedPlace;
  final ValueChanged<String> onSelectPlace;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        final points = List<Offset>.generate(placeNames.length, (i) {
          final seed = placeNames[i].hashCode.abs();
          final xFrac = 0.16 + ((seed % 100) / 100.0) * 0.68;
          final yFrac = 0.22 + (((seed ~/ 17) % 100) / 100.0) * 0.54;
          // 轻微错开防止重合
          final spread = (i % 3 - 1) * 0.04;
          return Offset(
            (xFrac + spread).clamp(0.14, 0.86) * w,
            (yFrac + (i.isEven ? -0.04 : 0.05)).clamp(0.18, 0.82) * h,
          );
        });

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _WarmContourMapPainter(points: points),
              ),
            ),
            if (placeNames.isEmpty)
              const Center(
                child: Text(
                  '等待你的第一处足迹',
                  style: AppTextStyles.caption,
                ),
              ),
            for (var i = 0; i < placeNames.length; i++)
              Positioned(
                left: points[i].dx - 44,
                top: points[i].dy - 26,
                child: GestureDetector(
                  onTap: () => onSelectPlace(placeNames[i]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxWidth: 92),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: selectedPlace == placeNames[i]
                              ? AppColors.primary
                              : Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.shadowWarm.withValues(alpha: 0.12),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          placeNames[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: selectedPlace == placeNames[i]
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: selectedPlace == placeNames[i] ? 13 : 10,
                        height: selectedPlace == placeNames[i] ? 13 : 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selectedPlace == placeNames[i]
                              ? AppColors.primaryPressed
                              : AppColors.locationPin,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WarmContourMapPainter extends CustomPainter {
  _WarmContourMapPainter({required this.points});

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF3ECE2);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // 细网格线
    final gridPaint = Paint()
      ..color = const Color(0xFFE7DDD0)
      ..strokeWidth = 0.8;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 柔和等高线曲线装饰
    final contourPaint = Paint()
      ..color = const Color(0xFFE2D4C3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 3; i++) {
      final r = 46.0 + i * 32.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.24, size.height * 0.72),
          width: r * 2.1,
          height: r * 1.35,
        ),
        contourPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.82, size.height * 0.28),
          width: r * 1.9,
          height: r * 1.2,
        ),
        contourPaint,
      );
    }

    // 连接各个足迹点的虚线轨迹
    if (points.length >= 2) {
      final dashPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;

      for (var i = 0; i < points.length - 1; i++) {
        final a = points[i];
        final b = points[i + 1];
        final dist = (b - a).distance;
        const dashLen = 5.0;
        const gapLen = 5.0;
        final dx = (b.dx - a.dx) / math.max(1, dist);
        final dy = (b.dy - a.dy) / math.max(1, dist);
        var covered = 0.0;
        while (covered < dist) {
          final end = math.min(covered + dashLen, dist);
          canvas.drawLine(
            Offset(a.dx + dx * covered, a.dy + dy * covered),
            Offset(a.dx + dx * end, a.dy + dy * end),
            dashPaint,
          );
          covered += dashLen + gapLen;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WarmContourMapPainter oldDelegate) =>
      oldDelegate.points != points;
}
