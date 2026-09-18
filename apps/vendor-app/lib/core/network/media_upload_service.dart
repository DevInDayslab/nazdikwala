import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

class MediaUploadResult {
  const MediaUploadResult({
    required this.url,
    required this.assetId,
    this.localPath,
  });

  final String url;
  final String assetId;
  final String? localPath;
}

class MediaUploadService {
  MediaUploadService(this._apiClient);

  final ApiClient _apiClient;

  Future<String> uploadImageFile({
    required String filePath,
    required String purpose,
  }) async {
    final result = await uploadImage(filePath: filePath, purpose: purpose);
    return result.url;
  }

  Future<MediaUploadResult> uploadImage({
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

    final assetId = intent['assetId'] as String? ?? '';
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
    return MediaUploadResult(
      url: (rawUrl.trim().isEmpty ? uploadPath : rawUrl).trim(),
      assetId: assetId,
    );
  }

  Future<MediaUploadResult> enhanceImage(String assetId) async {
    final enhanced = await _apiClient.postJson(
      '/v1/vendors/me/media/enhance',
      body: {'assetId': assetId},
      receiveTimeout: const Duration(seconds: 90),
    );
    final nextAssetId = enhanced['id'] as String? ?? '';
    final url = (enhanced['url'] as String? ?? '').trim();
    if (url.isEmpty) {
      throw StateError('Enhanced image URL missing');
    }

    final bytes = await _apiClient.getBytes(url);
    final mime = enhanced['mimeType'] as String? ?? 'image/jpeg';
    final ext = mime.contains('png')
        ? 'png'
        : mime.contains('webp')
            ? 'webp'
            : 'jpg';
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}nw_enhanced_$nextAssetId.$ext',
    );
    await file.writeAsBytes(bytes, flush: true);
    return MediaUploadResult(
      url: url,
      assetId: nextAssetId,
      localPath: file.path,
    );
  }
}

final mediaUploadServiceProvider = Provider<MediaUploadService>(
  (ref) => MediaUploadService(ref.watch(apiClientProvider)),
);
