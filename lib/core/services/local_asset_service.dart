import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

final localAssetServiceProvider = Provider<LocalAssetService>((ref) {
  return LocalAssetService();
});

class LocalAssetService {
  LocalAssetService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<File> saveImageFromUri(
    Uri uri, {
    String? suggestedName,
    String? mimeType,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final mediaDirectory = Directory(p.join(directory.path, 'saved_images'));
    await mediaDirectory.create(recursive: true);

    final extension = _resolveExtension(uri, mimeType: mimeType);
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${_sanitizeFileName(suggestedName ?? 'image')}$extension';
    final target = File(p.join(mediaDirectory.path, fileName));

    if (uri.scheme == 'file') {
      final source = File(uri.toFilePath());
      await source.copy(target.path);
      return target;
    }

    final response = await _dio.getUri<List<int>>(
      uri,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw const FileSystemException('图片内容为空，无法保存');
    }

    await target.writeAsBytes(bytes, flush: true);
    return target;
  }

  String _resolveExtension(Uri uri, {String? mimeType}) {
    final byMime = switch (mimeType) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      'image/gif' => '.gif',
      'image/jpeg' || 'image/jpg' => '.jpg',
      _ => null,
    };
    if (byMime != null) {
      return byMime;
    }

    final pathExtension = p.extension(uri.path);
    if (pathExtension.isNotEmpty) {
      return pathExtension;
    }
    return '.jpg';
  }

  String _sanitizeFileName(String value) {
    return value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
  }
}
