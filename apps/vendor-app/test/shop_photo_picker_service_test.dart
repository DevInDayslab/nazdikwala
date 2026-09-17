import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:vendor_app/features/onboarding/data/shop_photo_picker_service.dart';
import 'package:vendor_app/features/onboarding/domain/shop_panel_image.dart';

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
    tempDir = await Directory.systemTemp.createTemp('shop_photo_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('shop panel aspect matches customer TopRatedShopCard square tile', () {
    expect(ShopPanelImage.aspectRatio, 1);
  });

  test('cropToShopPanel exports a square JPEG at panel export size', () async {
    final source = img.Image(width: 800, height: 600);
    img.fill(source, color: img.ColorRgb8(255, 100, 40));
    final sourceFile = File('${tempDir.path}/source.jpg');
    await sourceFile.writeAsBytes(img.encodeJpg(source));

    final service = ImagePickerShopPhotoService();
    final croppedPath = await service.cropToShopPanel(
      sourcePath: sourceFile.path,
      scale: 1,
      focalOffset: Offset.zero,
      viewportSize: const Size(300, 300),
    );

    final bytes = await File(croppedPath).readAsBytes();
    final decoded = img.decodeImage(Uint8List.fromList(bytes));
    expect(decoded, isNotNull);
    expect(decoded!.width, ShopPanelImage.exportSizePx);
    expect(decoded.height, ShopPanelImage.exportSizePx);
    expect(decoded.width / decoded.height, ShopPanelImage.aspectRatio);
  });

  test('importPickedImage writes a unique JPEG and downscales huge gallery photos',
      () async {
    final source = img.Image(width: 4000, height: 1600);
    img.fill(source, color: img.ColorRgb8(20, 80, 180));
    final sourceFile = File('${tempDir.path}/gallery.png');
    await sourceFile.writeAsBytes(img.encodePng(source));

    final imported = await importPickedImage(sourceFile.path);
    expect(imported, isNot(sourceFile.path));
    expect(imported.endsWith('.jpg'), isTrue);

    final decoded = img.decodeImage(await File(imported).readAsBytes());
    expect(decoded, isNotNull);
    expect(decoded!.width, ImagePickerShopPhotoService.maxImportSidePx);
    expect(decoded.height, 768);
  });

  test('limitMaxSide leaves small images unscaled', () {
    final source = img.Image(width: 800, height: 400);
    final limited = limitMaxSide(source, 1920);
    expect(limited.width, 800);
    expect(limited.height, 400);
  });

  test('coverFitSize covers square viewport like BoxFit.cover', () {
    final fitted = coverFitSize(
      imageWidth: 800,
      imageHeight: 600,
      viewportSize: const Size(300, 300),
    );
    expect(fitted.height, 300);
    expect(fitted.width, closeTo(400, 0.001));
  });
}
