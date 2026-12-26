import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// 本地媒体持久化：压缩后存入 App 私有目录，数据库只保存相对路径
abstract final class MediaStorage {
  static const _folderName = 'journal_media';
  static const _uuid = Uuid();

  static Future<String> saveCompressedImage(String sourcePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(p.join(docsDir.path, _folderName));
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }

    final fileName = '${_uuid.v4()}.jpg';
    final targetPath = p.join(mediaDir.path, fileName);

    try {
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        targetPath,
        quality: 84,
        minWidth: 1280,
        minHeight: 1280,
      );
      if (result != null) {
        return p.join(_folderName, fileName);
      }
    } catch (_) {
      // 压缩不可用时（例如桌面测试或特定格式），回退为原文件拷贝
    }

    await File(sourcePath).copy(targetPath);
    return p.join(_folderName, fileName);
  }
}
