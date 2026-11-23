import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:customer_app/features/profile/data/profile_photo_crop_service.dart';
import 'package:customer_app/features/profile/domain/profile_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.tempPath);

  final String tempPath;

  @override
  Future<String?> getTemporaryPath() async => tempPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('profile_photo_crop_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('cropToProfile exports a square JPEG at profile export size', () async {
    final source = img.Image(width: 800, height: 600);
    img.fill(source, color: img.ColorRgb8(255, 100, 40));
    final sourceFile = File('${tempDir.path}/source.jpg');
    await sourceFile.writeAsBytes(img.encodeJpg(source));

    final service = ProfilePhotoCropService();
    final croppedPath = await service.cropToProfile(
      sourcePath: sourceFile.path,
      scale: 1,
      focalOffset: Offset.zero,
      viewportSize: const Size(300, 300),
    );

    final bytes = await File(croppedPath).readAsBytes();
    final decoded = img.decodeImage(Uint8List.fromList(bytes));
    expect(decoded, isNotNull);
    expect(decoded!.width, ProfileImage.exportSizePx);
    expect(decoded.height, ProfileImage.exportSizePx);
    expect(decoded.width / decoded.height, ProfileImage.aspectRatio);
  });
}
