import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

const _unsupportedPhotoMessage =
    'Enhancement needs a JPEG, PNG, or WebP product photo.';

String sniffUploadImageMime(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    throw StateError(_unsupportedPhotoMessage);
  }
  return 'image/jpeg';
}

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

  /// Uploads a short MP4 (already compressed) for a story.
  Future<String> uploadVideoFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) throw StateError('Video file not found');
    final bytes = await file.readAsBytes();
    final intent = await _apiClient.postJson(
      '/v1/media/upload-intents',
      body: {
        'purpose': 'story_video',
        'contentType': 'video/mp4',
        'byteSize': bytes.length,
      },
    );
    final uploadPath = intent['uploadUrl'] as String? ?? '';
    if (uploadPath.isEmpty) throw StateError('Upload URL missing');
    final uploaded = await _apiClient.putBytes(
      uploadPath,
      bytes: bytes,
      contentType: 'video/mp4',
    );
    final raw = (uploaded['url'] as String? ?? '').trim();
    return raw.isEmpty ? uploadPath : raw;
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
    final contentType = sniffUploadImageMime(bytes);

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

  Future<MediaUploadResult> enhanceImage(
    String assetId, {
    String kind = 'product',
  }) async {
    final enhanced = await _apiClient.postJson(
      '/v1/vendors/me/media/enhance',
      body: {'assetId': assetId, 'kind': kind},
      receiveTimeout: const Duration(seconds: 120),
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
