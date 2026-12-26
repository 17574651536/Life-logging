import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/journal_models.dart';
import '../utils/date_formatter.dart';

/// 零代码生成的 Drift (SQLite) 本地数据库封装，双端离线持久化
class JournalDatabase extends GeneratedDatabase {
  JournalDatabase._(super.executor);

  static Future<JournalDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'shiguangji.sqlite'));
    final executor = NativeDatabase.createInBackground(file);
    final db = JournalDatabase._(executor);
    await db._ensureSchemaAndSeed();
    return db;
  }

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {},
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _ensureSchemaAndSeed() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        content TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'daily',
        mood TEXT,
        weather TEXT,
        location_name TEXT,
        music_title TEXT,
        music_artist TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_private INTEGER NOT NULL DEFAULT 0,
        is_memory_highlight INTEGER NOT NULL DEFAULT 0,
        month_day_key INTEGER NOT NULL,
        recorded_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_entries_recorded_at ON entries(recorded_at DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_entries_month_day ON entries(month_day_key);',
    );
    await customStatement('''
      CREATE TABLE IF NOT EXISTS entry_media (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_id INTEGER NOT NULL,
        path TEXT NOT NULL,
        is_asset INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      );
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS entry_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_id INTEGER NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      );
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS entry_tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_id INTEGER NOT NULL,
        tag_name TEXT NOT NULL,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      );
    ''');

    final countRow =
        await customSelect('SELECT COUNT(*) AS cnt FROM entries').getSingle();
    final count = countRow.read<int>('cnt');
    if (count == 0) {
      await _seedDemoEntries();
    }
  }

  Future<void> _seedDemoEntries() async {
    final now = DateTime.now();

    // 1. 今天 15:30 —— 对应左屏第 1 条
    await createEntry(
      content: '周末的咖啡店，阳光刚刚好，猫咪在窗边睡得好香 ☕✨',
      category: '日常',
      mood: '惬意',
      weather: '晴朗',
      locationName: '树下咖啡馆',
      isFavorite: true,
      isPrivate: true,
      recordedAt: DateTime(now.year, now.month, now.day, 15, 30),
      mediaPaths: const [
        ('assets/seed_images/cafe_latte.jpg', true),
        ('assets/seed_images/cafe_table.jpg', true),
        ('assets/seed_images/cafe_cat.jpg', true),
      ],
      tags: const ['日常碎碎念', '治愈瞬间'],
      initialNotes: const ['这家店的燕麦拿铁真的一绝，下次还来～'],
    );

    // 2. 昨天 19:42 —— 对应左屏第 2 条
    final yesterday = now.subtract(const Duration(days: 1));
    await createEntry(
      content: '晚风很温柔，散步拍到了粉色的晚霞。',
      category: '情绪',
      mood: '浪漫',
      weather: '微风',
      locationName: '滨江步道',
      recordedAt:
          DateTime(yesterday.year, yesterday.month, yesterday.day, 19, 42),
      mediaPaths: const [
        ('assets/seed_images/pink_sunset.jpg', true),
      ],
      tags: const ['晚霞', '散步日记'],
    );

    // 3. 7月18日（或前几天）—— 对应中屏带书与花店的双图卡 + 音乐胶囊
    await createEntry(
      content: '今天读完了《生活之书》，楼下的小花店换了新招牌，阳光落在窗台特别温柔。',
      category: '灵感',
      mood: '治愈',
      weather: '晴朗',
      locationName: '杭州·向阳花房',
      musicTitle: '夏日微风',
      musicArtist: '原声轻音乐',
      recordedAt: now.subtract(const Duration(days: 5)),
      mediaPaths: const [
        ('assets/seed_images/open_book.jpg', true),
        ('assets/seed_images/flower_shop.jpg', true),
      ],
      tags: const ['阅读笔记', '花店'],
    );

    // 4. 1年前的今天 —— 对应中屏置顶「时光回顾 · 1年前的今天」
    await createEntry(
      content: '露营看日出，那一刻真的很治愈 ⛺✨',
      category: '旅行',
      mood: '自由',
      weather: '晴朗',
      locationName: '安吉星空营地',
      isFavorite: true,
      isMemoryHighlight: true,
      recordedAt: DateTime(now.year - 1, now.month, now.day, 5, 45),
      mediaPaths: const [
        ('assets/seed_images/camping_stars.jpg', true),
      ],
      tags: const ['露营', '那年今日'],
    );
  }

  Future<List<JournalEntry>> fetchAllEntries() async {
    final rows = await customSelect(
      'SELECT * FROM entries ORDER BY recorded_at DESC, id DESC',
    ).get();

    if (rows.isEmpty) return [];

    final mediaRows = await customSelect(
      'SELECT * FROM entry_media ORDER BY sort_order ASC, id ASC',
    ).get();
    final tagRows = await customSelect(
      'SELECT * FROM entry_tags ORDER BY id ASC',
    ).get();
    final noteRows = await customSelect(
      'SELECT * FROM entry_notes ORDER BY created_at ASC, id ASC',
    ).get();

    final mediaByEntry = <int, List<EntryMedia>>{};
    for (final r in mediaRows) {
      final entryId = r.read<int>('entry_id');
      mediaByEntry.putIfAbsent(entryId, () => []).add(
            EntryMedia(
              id: r.read<int>('id'),
              path: r.read<String>('path'),
              isAsset: r.read<int>('is_asset') == 1,
              sortOrder: r.read<int>('sort_order'),
            ),
          );
    }

    final tagsByEntry = <int, List<String>>{};
    for (final r in tagRows) {
      final entryId = r.read<int>('entry_id');
      tagsByEntry.putIfAbsent(entryId, () => []).add(r.read<String>('tag_name'));
    }

    final notesByEntry = <int, List<EntryNote>>{};
    for (final r in noteRows) {
      final entryId = r.read<int>('entry_id');
      notesByEntry.putIfAbsent(entryId, () => []).add(
            EntryNote(
              id: r.read<int>('id'),
              entryId: entryId,
              content: r.read<String>('content'),
              createdAt:
                  DateTime.fromMillisecondsSinceEpoch(r.read<int>('created_at')),
            ),
          );
    }

    return rows.map((r) {
      final id = r.read<int>('id');
      return JournalEntry(
        id: id,
        uuid: r.read<String>('uuid'),
        content: r.read<String>('content'),
        category: JournalCategories.normalizeLabel(r.read<String>('category')),
        mood: r.readNullable<String>('mood'),
        weather: r.readNullable<String>('weather'),
        locationName: r.readNullable<String>('location_name'),
        musicTitle: r.readNullable<String>('music_title'),
        musicArtist: r.readNullable<String>('music_artist'),
        isFavorite: r.read<int>('is_favorite') == 1,
        isPrivate: r.read<int>('is_private') == 1,
        isMemoryHighlight: r.read<int>('is_memory_highlight') == 1,
        recordedAt:
            DateTime.fromMillisecondsSinceEpoch(r.read<int>('recorded_at')),
        media: mediaByEntry[id] ?? const [],
        tags: tagsByEntry[id] ?? const [],
        notes: notesByEntry[id] ?? const [],
      );
    }).toList();
  }

  Future<Set<String>> fetchExistingUuids() async {
    final rows = await customSelect('SELECT uuid FROM entries').get();
    return rows.map((r) => r.read<String>('uuid')).toSet();
  }

  Future<int> createEntry({
    String? uuid,
    required String content,
    required String category,
    DateTime? recordedAt,
    String? mood,
    String? weather,
    String? locationName,
    String? musicTitle,
    String? musicArtist,
    bool isFavorite = false,
    bool isPrivate = false,
    bool isMemoryHighlight = false,
    List<(String path, bool isAsset)> mediaPaths = const [],
    List<String> tags = const [],
    List<String> initialNotes = const [],
    List<(String content, DateTime createdAt)>? initialNotesWithTime,
  }) async {
    final ts = recordedAt ?? DateTime.now();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final entryId = await customInsert(
      '''
      INSERT INTO entries (
        uuid, content, category, mood, weather, location_name,
        music_title, music_artist, is_favorite, is_private,
        is_memory_highlight, month_day_key, recorded_at, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      variables: [
        Variable.withString(
          (uuid != null && uuid.trim().isNotEmpty)
              ? uuid.trim()
              : const Uuid().v4(),
        ),
        Variable.withString(content.trim()),
        Variable.withString(JournalCategories.normalizeLabel(category)),
        Variable(mood),
        Variable(weather),
        Variable(locationName),
        Variable(musicTitle),
        Variable(musicArtist),
        Variable.withInt(isFavorite ? 1 : 0),
        Variable.withInt(isPrivate ? 1 : 0),
        Variable.withInt(isMemoryHighlight ? 1 : 0),
        Variable.withInt(DateFormatter.monthDayKey(ts)),
        Variable.withInt(ts.millisecondsSinceEpoch),
        Variable.withInt(nowMs),
        Variable.withInt(nowMs),
      ],
    );

    for (var i = 0; i < mediaPaths.length; i++) {
      final (path, isAsset) = mediaPaths[i];
      await customInsert(
        '''
        INSERT INTO entry_media (entry_id, path, is_asset, sort_order)
        VALUES (?, ?, ?, ?)
        ''',
        variables: [
          Variable.withInt(entryId),
          Variable.withString(path),
          Variable.withInt(isAsset ? 1 : 0),
          Variable.withInt(i),
        ],
      );
    }

    for (final tag in tags) {
      final clean = tag.trim().replaceAll('#', '');
      if (clean.isEmpty) continue;
      await customInsert(
        'INSERT INTO entry_tags (entry_id, tag_name) VALUES (?, ?)',
        variables: [Variable.withInt(entryId), Variable.withString(clean)],
      );
    }

    if (initialNotesWithTime != null) {
      for (final (content, createdAt) in initialNotesWithTime) {
        final clean = content.trim();
        if (clean.isEmpty) continue;
        await customInsert(
          'INSERT INTO entry_notes (entry_id, content, created_at) VALUES (?, ?, ?)',
          variables: [
            Variable.withInt(entryId),
            Variable.withString(clean),
            Variable.withInt(createdAt.millisecondsSinceEpoch),
          ],
        );
      }
    } else {
      for (final note in initialNotes) {
        final clean = note.trim();
        if (clean.isEmpty) continue;
        await customInsert(
          'INSERT INTO entry_notes (entry_id, content, created_at) VALUES (?, ?, ?)',
          variables: [
            Variable.withInt(entryId),
            Variable.withString(clean),
            Variable.withInt(nowMs),
          ],
        );
      }
    }

    return entryId;
  }

  Future<void> toggleFavorite(int entryId, bool value) async {
    await customUpdate(
      'UPDATE entries SET is_favorite = ?, updated_at = ? WHERE id = ?',
      variables: [
        Variable.withInt(value ? 1 : 0),
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
        Variable.withInt(entryId),
      ],
    );
  }

  Future<void> togglePrivate(int entryId, bool value) async {
    await customUpdate(
      'UPDATE entries SET is_private = ?, updated_at = ? WHERE id = ?',
      variables: [
        Variable.withInt(value ? 1 : 0),
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
        Variable.withInt(entryId),
      ],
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
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await customUpdate(
      '''
      UPDATE entries SET
        content = ?, category = ?, mood = ?, weather = ?,
        location_name = ?, music_title = ?, music_artist = ?,
        is_private = ?, updated_at = ?
      WHERE id = ?
      ''',
      variables: [
        Variable.withString(content.trim()),
        Variable.withString(JournalCategories.normalizeLabel(category)),
        Variable(mood),
        Variable(weather),
        Variable(locationName),
        Variable(musicTitle),
        Variable(musicArtist),
        Variable.withInt(isPrivate ? 1 : 0),
        Variable.withInt(nowMs),
        Variable.withInt(entryId),
      ],
    );

    await customUpdate(
      'DELETE FROM entry_media WHERE entry_id = ?',
      variables: [Variable.withInt(entryId)],
    );
    for (var i = 0; i < mediaPaths.length; i++) {
      final (path, isAsset) = mediaPaths[i];
      await customInsert(
        '''
        INSERT INTO entry_media (entry_id, path, is_asset, sort_order)
        VALUES (?, ?, ?, ?)
        ''',
        variables: [
          Variable.withInt(entryId),
          Variable.withString(path),
          Variable.withInt(isAsset ? 1 : 0),
          Variable.withInt(i),
        ],
      );
    }

    await customUpdate(
      'DELETE FROM entry_tags WHERE entry_id = ?',
      variables: [Variable.withInt(entryId)],
    );
    for (final tag in tags) {
      final clean = tag.trim().replaceAll('#', '');
      if (clean.isEmpty) continue;
      await customInsert(
        'INSERT INTO entry_tags (entry_id, tag_name) VALUES (?, ?)',
        variables: [Variable.withInt(entryId), Variable.withString(clean)],
      );
    }
  }

  Future<void> addNote(int entryId, String content) async {
    final clean = content.trim();
    if (clean.isEmpty) return;
    await customInsert(
      'INSERT INTO entry_notes (entry_id, content, created_at) VALUES (?, ?, ?)',
      variables: [
        Variable.withInt(entryId),
        Variable.withString(clean),
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
      ],
    );
  }

  Future<void> deleteEntry(int entryId) async {
    await customUpdate(
      'DELETE FROM entries WHERE id = ?',
      variables: [Variable.withInt(entryId)],
    );
  }
}
