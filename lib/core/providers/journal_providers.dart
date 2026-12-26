import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/journal_database.dart';
import '../models/journal_models.dart';

final documentsDirProvider = FutureProvider<String>((ref) async {
  final dir = await getApplicationDocumentsDirectory();
  return dir.path;
});

final journalDatabaseProvider = FutureProvider<JournalDatabase>((ref) async {
  return JournalDatabase.open();
});

class ProfileNotifier extends Notifier<ProfileSettings> {
  static const _kNickname = 'profile_nickname';
  static const _kBio = 'profile_bio';
  static const _kAvatar = 'profile_avatar';
  static const _kAvatarAsset = 'profile_avatar_is_asset';
  static const _kCover = 'profile_cover';
  static const _kCoverAsset = 'profile_cover_is_asset';
  static const _kCoverContain = 'profile_cover_contain';
  static const _kCoverAlignY = 'profile_cover_align_y';

  @override
  ProfileSettings build() {
    _load();
    return const ProfileSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = ProfileSettings(
      nickname: prefs.getString(_kNickname) ?? state.nickname,
      bio: prefs.getString(_kBio) ?? state.bio,
      avatarPath: prefs.getString(_kAvatar) ?? state.avatarPath,
      avatarIsAsset: prefs.getBool(_kAvatarAsset) ?? state.avatarIsAsset,
      coverPath: prefs.getString(_kCover) ?? state.coverPath,
      coverIsAsset: prefs.getBool(_kCoverAsset) ?? state.coverIsAsset,
      coverContain: prefs.getBool(_kCoverContain) ?? state.coverContain,
      coverAlignY: prefs.getDouble(_kCoverAlignY) ?? state.coverAlignY,
    );
  }

  Future<void> updateProfile({
    String? nickname,
    String? bio,
    String? avatarPath,
    bool? avatarIsAsset,
    String? coverPath,
    bool? coverIsAsset,
    bool? coverContain,
    double? coverAlignY,
  }) async {
    final next = state.copyWith(
      nickname: nickname,
      bio: bio,
      avatarPath: avatarPath,
      avatarIsAsset: avatarIsAsset,
      coverPath: coverPath,
      coverIsAsset: coverIsAsset,
      coverContain: coverContain,
      coverAlignY: coverAlignY,
    );
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNickname, next.nickname);
    await prefs.setString(_kBio, next.bio);
    await prefs.setString(_kAvatar, next.avatarPath);
    await prefs.setBool(_kAvatarAsset, next.avatarIsAsset);
    await prefs.setString(_kCover, next.coverPath);
    await prefs.setBool(_kCoverAsset, next.coverIsAsset);
    await prefs.setBool(_kCoverContain, next.coverContain);
    await prefs.setDouble(_kCoverAlignY, next.coverAlignY);
  }
}

final profileProvider =
    NotifierProvider<ProfileNotifier, ProfileSettings>(ProfileNotifier.new);

class EntriesNotifier extends AsyncNotifier<List<JournalEntry>> {
  @override
  Future<List<JournalEntry>> build() async {
    final db = await ref.watch(journalDatabaseProvider.future);
    return db.fetchAllEntries();
  }

  Future<void> refresh() async {
    final db = await ref.read(journalDatabaseProvider.future);
    state = AsyncData(await db.fetchAllEntries());
  }

  Future<void> addEntry({
    required String content,
    required String category,
    String? mood,
    String? weather,
    String? locationName,
    String? musicTitle,
    String? musicArtist,
    bool isPrivate = false,
    List<(String path, bool isAsset)> mediaPaths = const [],
    List<String> tags = const [],
  }) async {
    final db = await ref.read(journalDatabaseProvider.future);
    await db.createEntry(
      content: content,
      category: category,
      mood: mood,
      weather: weather,
      locationName: locationName,
      musicTitle: musicTitle,
      musicArtist: musicArtist,
      isPrivate: isPrivate,
      mediaPaths: mediaPaths,
      tags: tags,
    );
    state = AsyncData(await db.fetchAllEntries());
  }

  Future<void> toggleFavorite(JournalEntry entry) async {
    final db = await ref.read(journalDatabaseProvider.future);
    final nextVal = !entry.isFavorite;
    await db.toggleFavorite(entry.id, nextVal);
    final current = state.asData?.value ?? [];
    state = AsyncData(
      current
          .map((e) => e.id == entry.id ? e.copyWith(isFavorite: nextVal) : e)
          .toList(),
    );
  }

  Future<void> togglePrivate(JournalEntry entry) async {
    final db = await ref.read(journalDatabaseProvider.future);
    final nextVal = !entry.isPrivate;
    await db.togglePrivate(entry.id, nextVal);
    final current = state.asData?.value ?? [];
    state = AsyncData(
      current
          .map((e) => e.id == entry.id ? e.copyWith(isPrivate: nextVal) : e)
          .toList(),
    );
  }

  Future<void> updateEntry({
    required int entryId,
    required String content,
    required String category,
    String? mood,
    String? weather,
    String? locationName,
    String? musicTitle,
    String? musicArtist,
    bool isPrivate = false,
    List<(String path, bool isAsset)> mediaPaths = const [],
    List<String> tags = const [],
  }) async {
    final db = await ref.read(journalDatabaseProvider.future);
    await db.updateEntry(
      entryId: entryId,
      content: content,
      category: category,
      mood: mood,
      weather: weather,
      locationName: locationName,
      musicTitle: musicTitle,
      musicArtist: musicArtist,
      isPrivate: isPrivate,
      mediaPaths: mediaPaths,
      tags: tags,
    );
    state = AsyncData(await db.fetchAllEntries());
  }

  Future<void> appendNote(int entryId, String content) async {
    final db = await ref.read(journalDatabaseProvider.future);
    await db.addNote(entryId, content);
    state = AsyncData(await db.fetchAllEntries());
  }

  Future<void> deleteEntry(int entryId) async {
    final db = await ref.read(journalDatabaseProvider.future);
    await db.deleteEntry(entryId);
    final current = state.asData?.value ?? [];
    state = AsyncData(current.where((e) => e.id != entryId).toList());
  }
}

final entriesProvider =
    AsyncNotifierProvider<EntriesNotifier, List<JournalEntry>>(
  EntriesNotifier.new,
);

/// 拾光 Tab 内的视图切换：false = 时光流(左屏)，true = 碎碎念时间轴(中屏)
class HomeViewModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void setTimeline(bool value) => state = value;
  void toggle() => state = !state;
}

final isTimelineViewProvider =
    NotifierProvider<HomeViewModeNotifier, bool>(HomeViewModeNotifier.new);

class TimelineCategoryNotifier extends Notifier<String> {
  @override
  String build() => JournalCategories.all;
  void select(String category) => state = category;
}

final timelineCategoryProvider =
    NotifierProvider<TimelineCategoryNotifier, String>(
  TimelineCategoryNotifier.new,
);

/// 用户自定义选项（心情 / 分类 / 天气 / 标签），持久化保存在 SharedPreferences
class CustomOptionsNotifier extends Notifier<CustomOptionsState> {
  static const _kMoods = 'custom_options_moods';
  static const _kCategories = 'custom_options_categories';
  static const _kWeathers = 'custom_options_weathers';
  static const _kTags = 'custom_options_tags';
  static const _kLocations = 'custom_options_locations';
  static const _kLastLocation = 'custom_options_last_location';

  @override
  CustomOptionsState build() {
    _load();
    return const CustomOptionsState();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLast = prefs.getString(_kLastLocation);
    state = CustomOptionsState(
      moods: prefs.getStringList(_kMoods) ?? state.moods,
      categories: prefs.getStringList(_kCategories) ?? state.categories,
      weathers: prefs.getStringList(_kWeathers) ?? state.weathers,
      tags: prefs.getStringList(_kTags) ?? state.tags,
      locations: prefs.getStringList(_kLocations) ?? state.locations,
      lastLocation: (savedLast == null || savedLast.isEmpty) ? null : savedLast,
    );
  }

  Future<void> _saveList(String key, List<String> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, list);
  }

  Future<void> addMood(String value) async {
    final clean = value.trim();
    if (clean.isEmpty || state.moods.contains(clean)) return;
    final next = [...state.moods, clean];
    state = state.copyWith(moods: next);
    await _saveList(_kMoods, next);
  }

  Future<void> removeMood(String value) async {
    if (state.moods.length <= 1) return;
    final next = state.moods.where((e) => e != value).toList();
    state = state.copyWith(moods: next);
    await _saveList(_kMoods, next);
  }

  Future<void> addCategory(String value) async {
    final clean = value.trim();
    if (clean.isEmpty ||
        clean == JournalCategories.all ||
        state.categories.contains(clean)) {
      return;
    }
    final next = [...state.categories, clean];
    state = state.copyWith(categories: next);
    await _saveList(_kCategories, next);
  }

  Future<void> removeCategory(String value) async {
    if (state.categories.length <= 1) return;
    final next = state.categories.where((e) => e != value).toList();
    state = state.copyWith(categories: next);
    await _saveList(_kCategories, next);
  }

  Future<void> addWeather(String value) async {
    final clean = value.trim();
    if (clean.isEmpty || state.weathers.contains(clean)) return;
    final next = [...state.weathers, clean];
    state = state.copyWith(weathers: next);
    await _saveList(_kWeathers, next);
  }

  Future<void> removeWeather(String value) async {
    if (state.weathers.length <= 1) return;
    final next = state.weathers.where((e) => e != value).toList();
    state = state.copyWith(weathers: next);
    await _saveList(_kWeathers, next);
  }

  Future<void> addTag(String value) async {
    final clean = value.trim().replaceAll('#', '');
    if (clean.isEmpty || state.tags.contains(clean)) return;
    final next = [...state.tags, clean];
    state = state.copyWith(tags: next);
    await _saveList(_kTags, next);
  }

  Future<void> removeTag(String value) async {
    final next = state.tags.where((e) => e != value).toList();
    state = state.copyWith(tags: next);
    await _saveList(_kTags, next);
  }

  Future<void> addLocation(String value) async {
    final clean = value.trim();
    if (clean.isEmpty || clean == '无' || state.locations.contains(clean)) return;
    final next = [...state.locations, clean];
    state = state.copyWith(locations: next);
    await _saveList(_kLocations, next);
  }

  Future<void> removeLocation(String value) async {
    final next = state.locations.where((e) => e != value).toList();
    final nextLast = state.lastLocation == value ? null : state.lastLocation;
    state = state.copyWith(locations: next, lastLocation: nextLast);
    await _saveList(_kLocations, next);
    final prefs = await SharedPreferences.getInstance();
    if (nextLast == null) {
      await prefs.remove(_kLastLocation);
    }
  }

  Future<void> setLastLocation(String? value) async {
    final clean = value?.trim();
    final normalized = (clean == null || clean.isEmpty || clean == '无')
        ? null
        : clean;
    state = state.copyWith(lastLocation: normalized);
    final prefs = await SharedPreferences.getInstance();
    if (normalized == null) {
      await prefs.remove(_kLastLocation);
    } else {
      await prefs.setString(_kLastLocation, normalized);
    }
  }
}

final customOptionsProvider =
    NotifierProvider<CustomOptionsNotifier, CustomOptionsState>(
  CustomOptionsNotifier.new,
);

class TimelineSearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void updateQuery(String q) => state = q;
}

final timelineSearchProvider =
    NotifierProvider<TimelineSearchNotifier, String>(
  TimelineSearchNotifier.new,
);
