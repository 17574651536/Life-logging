import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../database/journal_database.dart';
import '../models/journal_models.dart';
import '../utils/date_formatter.dart';

class BackupExportResult {
  const BackupExportResult({
    required this.file,
    required this.entryCount,
    required this.photoCount,
  });

  final File file;
  final int entryCount;
  final int photoCount;
}

class ParsedBackup {
  const ParsedBackup({
    required this.raw,
    required this.entryCount,
    required this.photoCount,
    required this.customOptionCount,
    this.exportedAt,
  });

  final Map<String, dynamic> raw;
  final int entryCount;
  final int photoCount;
  final int customOptionCount;
  final DateTime? exportedAt;
}

class BackupImportResult {
  const BackupImportResult({
    required this.importedEntries,
    required this.skippedDuplicates,
    required this.restoredPhotos,
  });

  final int importedEntries;
  final int skippedDuplicates;
  final int restoredPhotos;
}

/// 跨设备完整备份与导入服务（含文字、备注、标签、自定义选项、名片与照片本体）
/// 采用自包含 JSON + Base64 图片格式，Android / iOS 完全通用
abstract final class BackupService {
  static const _formatV2 = 'shiguangji-backup-v2';
  static const _mediaFolder = 'journal_media';
  static const _uuid = Uuid();

  /// 构造与导出文件完全一致的 JSON 结构（供生产导出与单元测试共用）
  static Map<String, dynamic> buildPayload({
    required ProfileSettings profile,
    required CustomOptionsState options,
    required List<Map<String, dynamic>> exportedEntries,
    String? avatarB64,
    String? coverB64,
    DateTime? exportedAt,
  }) {
    final now = exportedAt ?? DateTime.now();
    return {
      'format': _formatV2,
      'app': '拾光记',
      'version': '1.0.0',
      'exported_at': now.toIso8601String(),
      'profile': {
        'nickname': profile.nickname,
        'bio': profile.bio,
        'avatar_path': profile.avatarPath,
        'avatar_is_asset': profile.avatarIsAsset,
        'avatar_b64': avatarB64,
        'cover_path': profile.coverPath,
        'cover_is_asset': profile.coverIsAsset,
        'cover_b64': coverB64,
        'cover_contain': profile.coverContain,
        'cover_align_y': profile.coverAlignY,
      },
      'custom_options': {
        'moods': options.moods,
        'categories': options.categories,
        'weathers': options.weathers,
        'tags': options.tags,
        'locations': options.locations,
        'last_location': options.lastLocation,
      },
      'entries': exportedEntries,
    };
  }

  static Future<BackupExportResult> exportFullBackup({
    required ProfileSettings profile,
    required CustomOptionsState options,
    required List<JournalEntry> entries,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docs.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    var photoCount = 0;

    Future<String?> encodeLocalFile(String path, bool isAsset) async {
      if (isAsset) return null;
      final fullPath = p.isAbsolute(path) ? path : p.join(docs.path, path);
      final file = File(fullPath);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      return base64Encode(bytes);
    }

    final exportedEntries = <Map<String, dynamic>>[];
    for (final e in entries) {
      final mediaItems = <Map<String, dynamic>>[];
      for (final m in e.media) {
        if (m.isAsset) {
          mediaItems.add({
            'path': m.path,
            'is_asset': true,
          });
        } else {
          final b64 = await encodeLocalFile(m.path, false);
          if (b64 != null) {
            photoCount++;
            mediaItems.add({
              'path': m.path,
              'is_asset': false,
              'ext': p.extension(m.path).isEmpty ? '.jpg' : p.extension(m.path),
              'data_b64': b64,
            });
          }
        }
      }

      exportedEntries.add({
        'uuid': e.uuid,
        'content': e.content,
        'category': e.categoryLabel,
        'mood': e.mood,
        'weather': e.weather,
        'location_name': e.locationName,
        'music_title': e.musicTitle,
        'music_artist': e.musicArtist,
        'is_favorite': e.isFavorite,
        'is_private': e.isPrivate,
        'is_memory_highlight': e.isMemoryHighlight,
        'recorded_at': e.recordedAt.toIso8601String(),
        'tags': e.tags,
        'notes': e.notes
            .map(
              (n) => {
                'content': n.content,
                'created_at': n.createdAt.toIso8601String(),
              },
            )
            .toList(),
        'media_items': mediaItems,
        // 兼容旧版字段
        'media': e.media.map((m) => m.path).toList(),
      });
    }

    final avatarB64 = await encodeLocalFile(
      profile.avatarPath,
      profile.avatarIsAsset,
    );
    final coverB64 = await encodeLocalFile(
      profile.coverPath,
      profile.coverIsAsset,
    );

    final now = DateTime.now();
    final stamp =
        '${now.year}${DateFormatter.twoDigits(now.month)}${DateFormatter.twoDigits(now.day)}_${DateFormatter.twoDigits(now.hour)}${DateFormatter.twoDigits(now.minute)}';
    final file = File(p.join(backupDir.path, 'shiguangji_backup_$stamp.json'));

    final payload = buildPayload(
      profile: profile,
      options: options,
      exportedEntries: exportedEntries,
      avatarB64: avatarB64,
      coverB64: coverB64,
      exportedAt: now,
    );

    await file.writeAsString(jsonEncode(payload));
    return BackupExportResult(
      file: file,
      entryCount: exportedEntries.length,
      photoCount: photoCount,
    );
  }

  static ParsedBackup parseBackupBytes(List<int> bytes) {
    final text = utf8.decode(bytes);
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('文件不是有效的 JSON 备份格式');
    }

    final entriesRaw = decoded['entries'];
    if (entriesRaw is! List) {
      throw const FormatException('备份文件中缺少记录数据（entries）');
    }

    var photos = 0;
    for (final item in entriesRaw) {
      if (item is Map<String, dynamic>) {
        final mediaItems = item['media_items'];
        if (mediaItems is List) {
          for (final m in mediaItems) {
            if (m is Map<String, dynamic> &&
                m['data_b64'] is String &&
                (m['data_b64'] as String).isNotEmpty) {
              photos++;
            }
          }
        }
      }
    }

    var optCount = 0;
    final opts = decoded['custom_options'];
    if (opts is Map<String, dynamic>) {
      for (final k in const ['moods', 'categories', 'weathers', 'tags', 'locations']) {
        final v = opts[k];
        if (v is List) optCount += v.length;
      }
    }

    DateTime? exportedAt;
    if (decoded['exported_at'] is String) {
      exportedAt = DateTime.tryParse(decoded['exported_at'] as String);
    }

    return ParsedBackup(
      raw: decoded,
      entryCount: entriesRaw.length,
      photoCount: photos,
      customOptionCount: optCount,
      exportedAt: exportedAt,
    );
  }

  static Future<BackupImportResult> importBackup({
    required ParsedBackup backup,
    required JournalDatabase db,
    required Future<void> Function({
      String? nickname,
      String? bio,
      String? avatarPath,
      bool? avatarIsAsset,
      String? coverPath,
      bool? coverIsAsset,
      bool? coverContain,
      double? coverAlignY,
    }) onRestoreProfile,
    required Future<void> Function(Map<String, dynamic> opts) onMergeOptions,
    bool restoreProfile = true,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(p.join(docs.path, _mediaFolder));
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }

    Future<String> writeBase64Image(String b64, {String ext = '.jpg'}) async {
      final safeExt = ext.startsWith('.') ? ext : '.$ext';
      final fileName = '${_uuid.v4()}$safeExt';
      final target = File(p.join(mediaDir.path, fileName));
      await target.writeAsBytes(base64Decode(b64));
      return p.join(_mediaFolder, fileName);
    }

    // 1. 合并自定义选项
    final opts = backup.raw['custom_options'];
    if (opts is Map<String, dynamic>) {
      await onMergeOptions(opts);
    }

    // 2. 恢复个人名片与头像/封面（可选）
    final profileRaw = backup.raw['profile'];
    if (restoreProfile && profileRaw is Map<String, dynamic>) {
      String? avatarPath;
      bool? avatarIsAsset;
      final avatarB64 = profileRaw['avatar_b64'];
      if (avatarB64 is String && avatarB64.isNotEmpty) {
        avatarPath = await writeBase64Image(avatarB64);
        avatarIsAsset = false;
      } else if (profileRaw['avatar_is_asset'] == true &&
          profileRaw['avatar_path'] is String) {
        avatarPath = profileRaw['avatar_path'] as String;
        avatarIsAsset = true;
      }

      String? coverPath;
      bool? coverIsAsset;
      final coverB64 = profileRaw['cover_b64'];
      if (coverB64 is String && coverB64.isNotEmpty) {
        coverPath = await writeBase64Image(coverB64);
        coverIsAsset = false;
      } else if (profileRaw['cover_is_asset'] == true &&
          profileRaw['cover_path'] is String) {
        coverPath = profileRaw['cover_path'] as String;
        coverIsAsset = true;
      }

      await onRestoreProfile(
        nickname: profileRaw['nickname'] is String
            ? (profileRaw['nickname'] as String)
            : null,
        bio: profileRaw['bio'] is String ? (profileRaw['bio'] as String) : null,
        avatarPath: avatarPath,
        avatarIsAsset: avatarIsAsset,
        coverPath: coverPath,
        coverIsAsset: coverIsAsset,
        coverContain: profileRaw['cover_contain'] is bool
            ? (profileRaw['cover_contain'] as bool)
            : null,
        coverAlignY: profileRaw['cover_align_y'] is num
            ? (profileRaw['cover_align_y'] as num).toDouble().clamp(-1.0, 1.0)
            : null,
      );
    }

    // 3. 按 UUID 去重导入记录与照片本体
    final existingUuids = await db.fetchExistingUuids();
    final entriesRaw = backup.raw['entries'] as List;

    var importedEntries = 0;
    var skippedDuplicates = 0;
    var restoredPhotos = 0;

    for (final rawItem in entriesRaw) {
      if (rawItem is! Map<String, dynamic>) continue;
      final uuid = (rawItem['uuid'] as String?)?.trim();
      if (uuid != null && uuid.isNotEmpty && existingUuids.contains(uuid)) {
        skippedDuplicates++;
        continue;
      }

      final content = (rawItem['content'] as String?) ?? '';
      final category =
          JournalCategories.normalizeLabel((rawItem['category'] as String?) ?? '日常');
      final recordedAt = rawItem['recorded_at'] is String
          ? (DateTime.tryParse(rawItem['recorded_at'] as String) ?? DateTime.now())
          : DateTime.now();

      final mediaPaths = <(String, bool)>[];
      final mediaItems = rawItem['media_items'];
      if (mediaItems is List) {
        for (final m in mediaItems) {
          if (m is! Map<String, dynamic>) continue;
          if (m['is_asset'] == true && m['path'] is String) {
            mediaPaths.add((m['path'] as String, true));
          } else if (m['data_b64'] is String &&
              (m['data_b64'] as String).isNotEmpty) {
            final ext = (m['ext'] as String?) ?? '.jpg';
            final rel = await writeBase64Image(m['data_b64'] as String, ext: ext);
            mediaPaths.add((rel, false));
            restoredPhotos++;
          }
        }
      } else if (rawItem['media'] is List) {
        // 兼容 v1 纯路径备份：仅保留内置演示资源路径
        for (final path in rawItem['media'] as List) {
          if (path is String && path.startsWith('assets/')) {
            mediaPaths.add((path, true));
          }
        }
      }

      final tags = <String>[];
      if (rawItem['tags'] is List) {
        for (final t in rawItem['tags'] as List) {
          if (t is String && t.trim().isNotEmpty) tags.add(t.trim());
        }
      }

      final notesWithTime = <(String, DateTime)>[];
      if (rawItem['notes'] is List) {
        for (final n in rawItem['notes'] as List) {
          if (n is Map<String, dynamic> && n['content'] is String) {
            final dt = n['created_at'] is String
                ? (DateTime.tryParse(n['created_at'] as String) ?? recordedAt)
                : recordedAt;
            notesWithTime.add((n['content'] as String, dt));
          }
        }
      }

      await db.createEntry(
        uuid: uuid,
        content: content,
        category: category,
        recordedAt: recordedAt,
        mood: rawItem['mood'] as String?,
        weather: rawItem['weather'] as String?,
        locationName: rawItem['location_name'] as String?,
        musicTitle: rawItem['music_title'] as String?,
        musicArtist: rawItem['music_artist'] as String?,
        isFavorite: rawItem['is_favorite'] == true,
        isPrivate: rawItem['is_private'] == true,
        isMemoryHighlight: rawItem['is_memory_highlight'] == true,
        mediaPaths: mediaPaths,
        tags: tags,
        initialNotesWithTime: notesWithTime,
      );

      if (uuid != null && uuid.isNotEmpty) {
        existingUuids.add(uuid);
      }
      importedEntries++;
    }

    return BackupImportResult(
      importedEntries: importedEntries,
      skippedDuplicates: skippedDuplicates,
      restoredPhotos: restoredPhotos,
    );
  }
}
