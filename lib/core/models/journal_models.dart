import 'package:flutter/foundation.dart';

/// 分类映射工具：兼容内置 key（daily/travel/inspiration/mood）与用户自定义中文分类名
abstract final class JournalCategories {
  static const String all = '全部';

  static const Map<String, String> _legacyKeyToLabel = {
    'daily': '日常',
    'travel': '旅行',
    'inspiration': '灵感',
    'mood': '情绪',
  };

  static const List<String> defaultCategories = ['日常', '旅行', '灵感', '情绪'];
  static const List<String> defaultMoods = ['治愈', '悠闲', '随笔', '惬意', '浪漫', '自由'];
  static const List<String> defaultWeathers = ['晴朗', '多云', '微风', '小雨'];
  static const List<String> defaultLocations = [
    '杭州·向阳花房',
    '树下咖啡馆',
    '滨江步道',
  ];
  static const List<String> defaultTags = [
    '日常碎碎念',
    '治愈瞬间',
    '晚霞',
    '阅读笔记',
    '散步日记',
  ];

  static String normalizeLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '日常';
    return _legacyKeyToLabel[trimmed] ?? trimmed;
  }
}

@immutable
class EntryMedia {
  const EntryMedia({
    required this.id,
    required this.path,
    this.isAsset = false,
    this.sortOrder = 0,
  });

  final int id;
  final String path; // asset 路径或相对 Documents 的文件路径
  final bool isAsset;
  final int sortOrder;
}

@immutable
class EntryNote {
  const EntryNote({
    required this.id,
    required this.entryId,
    required this.content,
    required this.createdAt,
  });

  final int id;
  final int entryId;
  final String content;
  final DateTime createdAt;
}

@immutable
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.uuid,
    required this.content,
    required this.category,
    required this.recordedAt,
    this.mood,
    this.weather,
    this.locationName,
    this.musicTitle,
    this.musicArtist,
    this.isFavorite = false,
    this.isPrivate = false,
    this.isMemoryHighlight = false,
    this.media = const [],
    this.tags = const [],
    this.notes = const [],
  });

  final int id;
  final String uuid;
  final String content;
  final String category; // 归一化中文分类名或自定义分类名
  final DateTime recordedAt;
  final String? mood;
  final String? weather;
  final String? locationName;
  final String? musicTitle;
  final String? musicArtist;
  final bool isFavorite;
  final bool isPrivate;
  final bool isMemoryHighlight;
  final List<EntryMedia> media;
  final List<String> tags;
  final List<EntryNote> notes;

  String get categoryLabel => JournalCategories.normalizeLabel(category);

  String? get musicDisplay {
    if (musicTitle == null || musicTitle!.trim().isEmpty) return null;
    if (musicArtist == null || musicArtist!.trim().isEmpty) {
      return '《$musicTitle》';
    }
    return '《$musicTitle》 - $musicArtist';
  }

  JournalEntry copyWith({
    bool? isFavorite,
    bool? isPrivate,
    List<EntryNote>? notes,
    List<String>? tags,
    List<EntryMedia>? media,
  }) {
    return JournalEntry(
      id: id,
      uuid: uuid,
      content: content,
      category: category,
      recordedAt: recordedAt,
      mood: mood,
      weather: weather,
      locationName: locationName,
      musicTitle: musicTitle,
      musicArtist: musicArtist,
      isFavorite: isFavorite ?? this.isFavorite,
      isPrivate: isPrivate ?? this.isPrivate,
      isMemoryHighlight: isMemoryHighlight,
      media: media ?? this.media,
      tags: tags ?? this.tags,
      notes: notes ?? this.notes,
    );
  }
}

@immutable
class ProfileSettings {
  const ProfileSettings({
    this.nickname = '林浅浅',
    this.bio = '收集生活的细碎美好 ✨',
    this.avatarPath = 'assets/seed_images/avatar_user.jpg',
    this.avatarIsAsset = true,
    this.coverPath = 'assets/seed_images/cover_sunset.jpg',
    this.coverIsAsset = true,
    this.coverContain = false,
    this.coverAlignY = 0.0,
  });

  final String nickname;
  final String bio;
  final String avatarPath;
  final bool avatarIsAsset;
  final String coverPath;
  final bool coverIsAsset;
  final bool coverContain; // true: 完整显示不裁切；false: 铺满
  final double coverAlignY; // -1.0 (顶) ~ 1.0 (底)

  ProfileSettings copyWith({
    String? nickname,
    String? bio,
    String? avatarPath,
    bool? avatarIsAsset,
    String? coverPath,
    bool? coverIsAsset,
    bool? coverContain,
    double? coverAlignY,
  }) {
    return ProfileSettings(
      nickname: nickname ?? this.nickname,
      bio: bio ?? this.bio,
      avatarPath: avatarPath ?? this.avatarPath,
      avatarIsAsset: avatarIsAsset ?? this.avatarIsAsset,
      coverPath: coverPath ?? this.coverPath,
      coverIsAsset: coverIsAsset ?? this.coverIsAsset,
      coverContain: coverContain ?? this.coverContain,
      coverAlignY: coverAlignY ?? this.coverAlignY,
    );
  }
}

@immutable
class CustomOptionsState {
  const CustomOptionsState({
    this.moods = JournalCategories.defaultMoods,
    this.categories = JournalCategories.defaultCategories,
    this.weathers = JournalCategories.defaultWeathers,
    this.tags = JournalCategories.defaultTags,
    this.locations = JournalCategories.defaultLocations,
    this.lastLocation,
  });

  final List<String> moods;
  final List<String> categories;
  final List<String> weathers;
  final List<String> tags;
  final List<String> locations;
  final String? lastLocation;

  CustomOptionsState copyWith({
    List<String>? moods,
    List<String>? categories,
    List<String>? weathers,
    List<String>? tags,
    List<String>? locations,
    Object? lastLocation = _sentinel,
  }) {
    return CustomOptionsState(
      moods: moods ?? this.moods,
      categories: categories ?? this.categories,
      weathers: weathers ?? this.weathers,
      tags: tags ?? this.tags,
      locations: locations ?? this.locations,
      lastLocation: identical(lastLocation, _sentinel)
          ? this.lastLocation
          : lastLocation as String?,
    );
  }
}

const Object _sentinel = Object();
