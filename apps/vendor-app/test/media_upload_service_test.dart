import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/network/media_upload_service.dart';

void main() {
  test('sniffUploadImageMime reads jpeg/png/webp magic bytes', () {
    expect(sniffUploadImageMime([0xff, 0xd8, 0xff, 0xd9]), 'image/jpeg');
    expect(
      sniffUploadImageMime([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
      'image/png',
    );
    expect(
      sniffUploadImageMime('RIFF....WEBP'.codeUnits),
      'image/webp',
    );
  });

  test('sniffUploadImageMime rejects HEIC/ftyp', () {
    final heic = List<int>.filled(12, 0);
    heic.setRange(4, 8, 'ftyp'.codeUnits);
    expect(
      () => sniffUploadImageMime(heic),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('JPEG, PNG, or WebP'),
        ),
      ),
    );
  });
}
