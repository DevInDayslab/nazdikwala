import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'api_url_resolver.dart';

class MediaUploadService {
  MediaUploadService(this._apiClient);

  final ApiClient _apiClient;

  Future<String> uploadImageFile({
    required String filePath,
    required String purpose,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw StateError('Image file not found');
    }

    final bytes = await file.readAsBytes();
    const contentType = 'image/jpeg';

    final intent = await _apiClient.postJson(
      '/v1/media/upload-intents',
      body: {
        'purpose': purpose,
        'contentType': contentType,
        'byteSize': bytes.length,
      },
    );

    final uploadPath = intent['uploadUrl'] as String? ?? '';
    if (uploadPath.isEmpty) {
      throw StateError('Upload URL missing from media intent');
    }

    final uploaded = await _apiClient.putBytes(
      uploadPath,
      bytes: bytes,
      contentType: contentType,
    );

    final rawUrl = uploaded['url'] as String? ?? uploadPath;
    return ApiUrlResolver.resolve(rawUrl) ?? rawUrl;
  }
}

final mediaUploadServiceProvider = Provider<MediaUploadService>(
  (ref) => MediaUploadService(ref.watch(apiClientProvider)),
);
