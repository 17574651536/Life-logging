import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shiguangji/core/backup/backup_service.dart';
import 'package:shiguangji/core/models/journal_models.dart';

void main() {
  group('BackupService round-trip format consistency', () {
    test('payload exported JSON matches parseBackupBytes including cover and locations', () {
      final exportedAt = DateTime(2026, 12, 26, 21, 45);
      final recordedAt = DateTime(2026, 12, 20, 15, 30);
      final noteAt = DateTime(2026, 12, 21, 9, 10);
      final fakeJpgB64 = base64Encode([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02]);

      final payload = BackupService.buildPayload(
        profile: const ProfileSettings(
          nickname: '浅浅',
          bio: '热爱生活 ✨',
          coverContain: true,
          coverAlignY: -0.4,
        ),
        options: const CustomOptionsState(
          moods: ['治愈', '开心'],
          categories: ['日常', '美食'],
          weathers: ['晴朗', '微风'],
          tags: ['咖啡日记'],
          locations: ['家里', '西湖边'],
          lastLocation: '西湖边',
        ),
        avatarB64: fakeJpgB64,
        coverB64: null,
        exportedAt: exportedAt,
        exportedEntries: [
          {
            'uuid': 'entry-uuid-001',
            'content': '今天喝到了超好喝的桂花拿铁 ☕',
            'category': '美食',
            'mood': '开心',
            'weather': '晴朗',
            'location_name': '西湖边',
            'music_title': '夏日微风',
            'music_artist': '原声轻音乐',
            'is_favorite': true,
            'is_private': true,
            'is_memory_highlight': false,
            'recorded_at': recordedAt.toIso8601String(),
            'tags': ['咖啡日记'],
            'notes': [
              {
                'content': '下次再来点半糖',
                'created_at': noteAt.toIso8601String(),
              },
            ],
            'media_items': [
              {
                'path': 'journal_media/sample.jpg',
                'is_asset': false,
                'ext': '.jpg',
                'data_b64': fakeJpgB64,
              },
            ],
          },
        ],
      );

      final bytes = utf8.encode(jsonEncode(payload));
      final parsed = BackupService.parseBackupBytes(bytes);

      expect(parsed.entryCount, 1);
      expect(parsed.photoCount, 1);
      expect(parsed.customOptionCount, 9);
      expect(parsed.exportedAt, exportedAt);

      final p = parsed.raw['profile'] as Map<String, dynamic>;
      expect(p['cover_contain'], true);
      expect(p['cover_align_y'], -0.4);

      final o = parsed.raw['custom_options'] as Map<String, dynamic>;
      expect(o['locations'], ['家里', '西湖边']);
      expect(o['last_location'], '西湖边');

      final e = (parsed.raw['entries'] as List).first as Map<String, dynamic>;
      expect(e['uuid'], 'entry-uuid-001');
      expect(e['category'], '美食');
      expect(e['is_favorite'], true);
      expect(e['is_private'], true);
      expect(DateTime.parse(e['recorded_at'] as String), recordedAt);
      final note = (e['notes'] as List).first as Map<String, dynamic>;
      expect(DateTime.parse(note['created_at'] as String), noteAt);
      expect(note['content'], '下次再来点半糖');
      final media = (e['media_items'] as List).first as Map<String, dynamic>;
      expect(
        base64Decode(media['data_b64'] as String),
        [0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02],
      );
    });

    test('old backup without new optional cover/location fields still parses cleanly', () {
      final legacy = {
        'format': 'shiguangji-backup-v2',
        'profile': {'nickname': '旧设备用户', 'bio': '测试'},
        'custom_options': {
          'moods': ['治愈'],
          'categories': ['日常'],
          'weathers': ['晴朗'],
          'tags': ['碎碎念'],
        },
        'entries': [
          {
            'uuid': 'legacy-001',
            'content': '旧备份记录',
            'category': '日常',
            'recorded_at': DateTime(2026, 12, 1).toIso8601String(),
          },
        ],
      };

      final parsed = BackupService.parseBackupBytes(utf8.encode(jsonEncode(legacy)));
      expect(parsed.entryCount, 1);
      expect(parsed.customOptionCount, 4);
      final p = parsed.raw['profile'] as Map<String, dynamic>;
      expect(p['cover_contain'], isNull);
    });

    test('rejects invalid backup JSON cleanly', () {
      expect(
        () => BackupService.parseBackupBytes(utf8.encode('{"hello":"world"}')),
        throwsFormatException,
      );
      expect(
        () => BackupService.parseBackupBytes(utf8.encode('not-json')),
        throwsFormatException,
      );
    });
  });
}
