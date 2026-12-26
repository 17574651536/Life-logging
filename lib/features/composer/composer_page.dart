import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/media/media_storage.dart';
import '../../core/models/journal_models.dart';
import '../../core/providers/journal_providers.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/chip_pill.dart';
import '../../shared/widgets/svg_icon.dart';

class _DraftPhoto {
  const _DraftPhoto({
    required this.path,
    required this.isAsset,
    required this.alreadyStored,
  });

  final String path;
  final bool isAsset;
  final bool alreadyStored;
}

/// 右屏：记录此刻（支持新建、编辑、自定义心情/分类/天气/标签）
class ComposerPage extends ConsumerStatefulWidget {
  const ComposerPage({super.key, this.initialEntry});

  final JournalEntry? initialEntry;

  static Future<void> open(BuildContext context, {JournalEntry? initialEntry}) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => ComposerPage(initialEntry: initialEntry),
      ),
    );
  }

  @override
  ConsumerState<ComposerPage> createState() => _ComposerPageState();
}

class _ComposerPageState extends ConsumerState<ComposerPage> {
  late final TextEditingController _contentCtrl;
  final List<_DraftPhoto> _draftPhotos = [];

  String? _location;
  String _selectedMood = '治愈';
  String _selectedWeather = '晴朗';
  String _category = '日常';
  bool _isPrivate = false;
  String? _musicTitle;
  String? _musicArtist;
  final Set<String> _selectedTags = {};
  bool _saving = false;

  bool get _isEditing => widget.initialEntry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.initialEntry;
    _contentCtrl = TextEditingController(text: entry?.content ?? '');

    if (entry != null) {
      final rawLoc = entry.locationName?.trim();
      _location = (rawLoc == null || rawLoc.isEmpty || rawLoc == '无')
          ? null
          : rawLoc;
      _selectedMood = entry.mood ?? '治愈';
      _selectedWeather = entry.weather ?? '晴朗';
      _category = entry.categoryLabel;
      _isPrivate = entry.isPrivate;
      _musicTitle = entry.musicTitle;
      _musicArtist = entry.musicArtist;
      _selectedTags.addAll(entry.tags);
      for (final m in entry.media) {
        _draftPhotos.add(
          _DraftPhoto(path: m.path, isAsset: m.isAsset, alreadyStored: true),
        );
      }
    } else {
      // 默认选中上一次使用过的位置（没有则为空，不再写死「杭州·向阳花房」）
      _location = ref.read(customOptionsProvider).lastLocation;
      _selectedTags.addAll({'日常碎碎念', '治愈瞬间'});
    }
  }

  @override
  void dispose() {
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final remaining = 6 - _draftPhotos.length;
    if (remaining <= 0) return;
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(limit: remaining);
    if (files.isEmpty) return;
    setState(() {
      for (final f in files) {
        if (_draftPhotos.length < 6) {
          _draftPhotos.add(
            _DraftPhoto(path: f.path, isAsset: false, alreadyStored: false),
          );
        }
      }
    });
  }

  Future<void> _publish() async {
    final text = _contentCtrl.text.trim();
    if (text.isEmpty && _draftPhotos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('写点文字或添加一张照片再发布吧～')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final stored = <(String, bool)>[];
      for (final photo in _draftPhotos) {
        if (photo.alreadyStored) {
          stored.add((photo.path, photo.isAsset));
        } else {
          final savedRel = await MediaStorage.saveCompressedImage(photo.path);
          stored.add((savedRel, false));
        }
      }

      if (_isEditing) {
        await ref.read(entriesProvider.notifier).updateEntry(
              entryId: widget.initialEntry!.id,
              content: text.isEmpty ? '记录一个当下的瞬间 ✨' : text,
              category: _category,
              mood: _selectedMood,
              weather: _selectedWeather,
              locationName: _location,
              musicTitle: _musicTitle,
              musicArtist: _musicArtist,
              isPrivate: _isPrivate,
              mediaPaths: stored,
              tags: _selectedTags.toList(),
            );
      } else {
        await ref.read(entriesProvider.notifier).addEntry(
              content: text.isEmpty ? '记录一个当下的瞬间 ✨' : text,
              category: _category,
              mood: _selectedMood,
              weather: _selectedWeather,
              locationName: _location,
              musicTitle: _musicTitle,
              musicArtist: _musicArtist,
              isPrivate: _isPrivate,
              mediaPaths: stored,
              tags: _selectedTags.toList(),
            );
      }

      // 记住本次选择的位置作为下次新建的默认值
      if (_location != null && _location!.trim().isNotEmpty) {
        await ref.read(customOptionsProvider.notifier).addLocation(_location!);
      }
      await ref
          .read(customOptionsProvider.notifier)
          .setLastLocation(_location);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isEditing ? '已更新记录 ✨' : '已保存到时光流 ✨')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<String> _mergeCurrent(List<String> list, String current) {
    if (current.isEmpty || list.contains(current)) return list;
    return [...list, current];
  }

  @override
  Widget build(BuildContext context) {
    final docsDir = ref.watch(documentsDirProvider).asData?.value ?? '';
    final options = ref.watch(customOptionsProvider);
    final moods = _mergeCurrent(options.moods, _selectedMood);
    final categories = _mergeCurrent(options.categories, _category);
    final weathers = _mergeCurrent(options.weathers, _selectedWeather);
    final locations = _mergeCurrent(options.locations, _location ?? '');
    final tags = <String>[
      ...options.tags,
      ..._selectedTags.where((t) => !options.tags.contains(t)),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text(
                  '取消',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    _isEditing ? '编辑记录' : '记录此刻',
                    style: AppTextStyles.navTitle,
                  ),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor:
                      AppColors.primary.withValues(alpha: 0.45),
                  minimumSize: const Size(64, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _saving ? null : _publish,
                child: _saving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isEditing ? '保存' : '发布',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 36,
        ),
        children: [
          // 顶部纯白输入区 + 3×2 照片选择网格
          Container(
            color: AppColors.card,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _contentCtrl,
                  minLines: 4,
                  maxLines: 8,
                  style: AppTextStyles.body.copyWith(fontSize: 15.5),
                  decoration: const InputDecoration(
                    hintText: '记录当下的心情、照片或碎碎念...',
                    hintStyle: TextStyle(
                      fontSize: 15,
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 6,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.0,
                  ),
                  itemBuilder: (context, index) {
                    if (index < _draftPhotos.length) {
                      final photo = _draftPhotos[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: photo.alreadyStored
                                ? AppMediaImage(
                                    path: photo.path,
                                    isAsset: photo.isAsset,
                                    documentsDir: docsDir,
                                  )
                                : Image.file(
                                    File(photo.path),
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          Positioned(
                            top: 5,
                            right: 5,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _draftPhotos.removeAt(index)),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.48),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return GestureDetector(
                      onTap: _pickPhotos,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.border,
                            width: 1,
                          ),
                        ),
                        child: const Center(
                          child: AppSvgIcon(
                            'plus',
                            size: 26,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // 设置选项列表（全部支持 + 自定义 与长按删除）
          Container(
            color: AppColors.card,
            child: Column(
              children: [
                _SettingsRow(
                  icon: 'location',
                  label: '添加位置',
                  trailing: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChipPill(
                          label: '不添加',
                          backgroundColor: _location == null
                              ? AppColors.primaryTint
                              : AppColors.tagBg,
                          borderColor: _location == null
                              ? AppColors.primaryLight
                              : Colors.transparent,
                          textColor: _location == null
                              ? AppColors.primaryPressed
                              : AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          fontSize: 12,
                          onTap: () {
                            setState(() => _location = null);
                            ref
                                .read(customOptionsProvider.notifier)
                                .setLastLocation(null);
                          },
                        ),
                        ...locations.map((loc) {
                          final active = _location == loc;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChipPill(
                              label: loc,
                              backgroundColor: active
                                  ? AppColors.primaryTint
                                  : AppColors.tagBg,
                              borderColor: active
                                  ? AppColors.locationPin
                                  : Colors.transparent,
                              textColor: active
                                  ? AppColors.primaryPressed
                                  : AppColors.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              fontSize: 12,
                              onTap: () {
                                setState(() => _location = loc);
                                ref
                                    .read(customOptionsProvider.notifier)
                                    .setLastLocation(loc);
                              },
                              onLongPress: () => _confirmRemoveOption(
                                typeLabel: '位置',
                                value: loc,
                                onConfirm: () async {
                                  await ref
                                      .read(customOptionsProvider.notifier)
                                      .removeLocation(loc);
                                  if (_location == loc && mounted) {
                                    setState(() => _location = null);
                                  }
                                },
                              ),
                            ),
                          );
                        }),
                        _AddCustomChip(onTap: _addCustomLocation),
                      ],
                    ),
                  ),
                ),
                const Divider(indent: 48, height: 1),
                _SettingsRow(
                  icon: 'mood',
                  label: '添加心情',
                  trailing: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...moods.map((m) {
                          final active = _selectedMood == m;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChipPill(
                              label: m,
                              backgroundColor: active
                                  ? AppColors.moodChipActiveBg
                                  : AppColors.tagBg,
                              borderColor: active
                                  ? AppColors.weatherSun
                                  : Colors.transparent,
                              textColor: active
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              fontSize: 12,
                              onTap: () => setState(() => _selectedMood = m),
                              onLongPress: () => _confirmRemoveOption(
                                typeLabel: '心情',
                                value: m,
                                onConfirm: () async {
                                  await ref
                                      .read(customOptionsProvider.notifier)
                                      .removeMood(m);
                                  final nextList = ref
                                      .read(customOptionsProvider)
                                      .moods;
                                  if (_selectedMood == m &&
                                      nextList.isNotEmpty) {
                                    setState(
                                      () => _selectedMood = nextList.first,
                                    );
                                  }
                                },
                              ),
                            ),
                          );
                        }),
                        _AddCustomChip(onTap: _addCustomMood),
                      ],
                    ),
                  ),
                ),
                const Divider(indent: 48, height: 1),
                _SettingsRow(
                  icon: 'feed_view',
                  label: '归属分类',
                  trailing: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...categories.map((cat) {
                          final active = _category == cat;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChipPill(
                              label: cat,
                              backgroundColor:
                                  active ? AppColors.primary : AppColors.tagBg,
                              textColor: active
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              fontSize: 12,
                              onTap: () => setState(() => _category = cat),
                              onLongPress: () => _confirmRemoveOption(
                                typeLabel: '分类',
                                value: cat,
                                onConfirm: () async {
                                  await ref
                                      .read(customOptionsProvider.notifier)
                                      .removeCategory(cat);
                                  final nextList = ref
                                      .read(customOptionsProvider)
                                      .categories;
                                  if (_category == cat && nextList.isNotEmpty) {
                                    setState(() => _category = nextList.first);
                                  }
                                },
                              ),
                            ),
                          );
                        }),
                        _AddCustomChip(onTap: _addCustomCategory),
                      ],
                    ),
                  ),
                ),
                const Divider(indent: 48, height: 1),
                _SettingsRow(
                  icon: 'lock',
                  label: '私密记录',
                  trailing: Switch.adaptive(
                    value: _isPrivate,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => setState(() => _isPrivate = v),
                  ),
                ),
                const Divider(indent: 48, height: 1),
                _SettingsRow(
                  icon: 'weather_sun',
                  label: '当前天气',
                  trailing: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...weathers.map((w) {
                          final active = _selectedWeather == w;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChipPill(
                              label: w,
                              backgroundColor: active
                                  ? AppColors.weatherChipBg
                                  : AppColors.tagBg,
                              textColor: active
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              fontSize: 12,
                              onTap: () => setState(() => _selectedWeather = w),
                              onLongPress: () => _confirmRemoveOption(
                                typeLabel: '天气',
                                value: w,
                                onConfirm: () async {
                                  await ref
                                      .read(customOptionsProvider.notifier)
                                      .removeWeather(w);
                                  final nextList = ref
                                      .read(customOptionsProvider)
                                      .weathers;
                                  if (_selectedWeather == w &&
                                      nextList.isNotEmpty) {
                                    setState(
                                      () => _selectedWeather = nextList.first,
                                    );
                                  }
                                },
                              ),
                            ),
                          );
                        }),
                        _AddCustomChip(onTap: _addCustomWeather),
                      ],
                    ),
                  ),
                ),
                const Divider(indent: 48, height: 1),
                _SettingsRow(
                  icon: 'music',
                  label: '添加背景音乐',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_musicTitle != null && _musicTitle!.isNotEmpty)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 145),
                          child: Text(
                            _musicArtist == null || _musicArtist!.isEmpty
                                ? '《$_musicTitle》'
                                : '《$_musicTitle》 - $_musicArtist',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.primary,
                            ),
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
                  onTap: _editMusic,
                ),
                const Divider(indent: 48, height: 1),
                _SettingsRow(
                  icon: 'tag',
                  label: '标签',
                  trailing: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...tags.map((tag) {
                          final active = _selectedTags.contains(tag);
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChipPill(
                              label: '#$tag',
                              backgroundColor: active
                                  ? AppColors.primaryTint
                                  : AppColors.tagBg,
                              borderColor: active
                                  ? AppColors.primaryLight
                                  : Colors.transparent,
                              textColor: active
                                  ? AppColors.primaryPressed
                                  : AppColors.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              fontSize: 12,
                              onTap: () {
                                setState(() {
                                  if (active) {
                                    _selectedTags.remove(tag);
                                  } else {
                                    _selectedTags.add(tag);
                                  }
                                });
                              },
                              onLongPress: () => _confirmRemoveOption(
                                typeLabel: '标签',
                                value: '#$tag',
                                onConfirm: () async {
                                  await ref
                                      .read(customOptionsProvider.notifier)
                                      .removeTag(tag);
                                  setState(() => _selectedTags.remove(tag));
                                },
                              ),
                            ),
                          );
                        }),
                        _AddCustomChip(onTap: _addCustomTag),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          const Center(
            child: Text(
              '长按任意位置 / 心情 / 分类 / 天气 / 标签可删除',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemoveOption({
    required String typeLabel,
    required String value,
    required Future<void> Function() onConfirm,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('删除$typeLabel「$value」？', style: AppTextStyles.cardTitle),
        content: const Text(
          '删除后不会影响已发布的旧记录，仅从选项列表中移除。',
          style: AppTextStyles.caption,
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.heart),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onConfirm();
    }
  }

  Future<void> _addCustomMood() async {
    final res = await showSingleTextInputDialog(
      context,
      title: '新增心情',
      hintText: '如：开心、放松、微醺',
      confirmText: '添加',
    );
    if (res != null && res.isNotEmpty) {
      await ref.read(customOptionsProvider.notifier).addMood(res);
      if (mounted) setState(() => _selectedMood = res);
    }
  }

  Future<void> _addCustomCategory() async {
    final res = await showSingleTextInputDialog(
      context,
      title: '新增分类',
      hintText: '如：美食、学习、运动',
      confirmText: '添加',
    );
    if (res != null && res.isNotEmpty && res != JournalCategories.all) {
      await ref.read(customOptionsProvider.notifier).addCategory(res);
      if (mounted) setState(() => _category = res);
    }
  }

  Future<void> _addCustomWeather() async {
    final res = await showSingleTextInputDialog(
      context,
      title: '新增天气',
      hintText: '如：阵雨、大风、初雪',
      confirmText: '添加',
    );
    if (res != null && res.isNotEmpty) {
      await ref.read(customOptionsProvider.notifier).addWeather(res);
      if (mounted) setState(() => _selectedWeather = res);
    }
  }

  Future<void> _addCustomTag() async {
    final res = await showSingleTextInputDialog(
      context,
      title: '新增标签',
      hintText: '如：咖啡日记',
      prefixText: '# ',
      confirmText: '添加',
    );
    final clean = res?.replaceAll('#', '').trim() ?? '';
    if (clean.isNotEmpty) {
      await ref.read(customOptionsProvider.notifier).addTag(clean);
      if (mounted) setState(() => _selectedTags.add(clean));
    }
  }

  Future<void> _addCustomLocation() async {
    final res = await showSingleTextInputDialog(
      context,
      title: '新增常用位置',
      hintText: '如：家里、公司、西湖边',
      confirmText: '添加',
    );
    final clean = res?.trim() ?? '';
    if (clean.isNotEmpty && clean != '无') {
      await ref.read(customOptionsProvider.notifier).addLocation(clean);
      await ref.read(customOptionsProvider.notifier).setLastLocation(clean);
      if (mounted) setState(() => _location = clean);
    }
  }

  Future<void> _editMusic() async {
    final res = await showMusicInputDialog(
      context,
      initialTitle: _musicTitle ?? '',
      initialArtist: _musicArtist ?? '',
    );
    if (res != null && mounted) {
      setState(() {
        _musicTitle = res.$1.isEmpty ? null : res.$1;
        _musicArtist = res.$2.isEmpty ? null : res.$2;
      });
    }
  }
}

class _AddCustomChip extends StatelessWidget {
  const _AddCustomChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ChipPill(
        label: '+ 自定义',
        backgroundColor: AppColors.background,
        borderColor: AppColors.border,
        textColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        fontSize: 12,
        onTap: onTap,
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.trailing,
    this.onTap,
  });

  final String icon;
  final String label;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            AppSvgIcon(icon, size: 19, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: trailing,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
