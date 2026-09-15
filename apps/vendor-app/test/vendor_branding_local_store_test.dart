import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/onboarding/data/vendor_branding_local_store.dart';

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.docsPath);

  final String docsPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => docsPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docsDir;

  setUp(() async {
    docsDir = await Directory.systemTemp.createTemp('vendor_branding_test_');
    PathProviderPlatform.instance = _FakePathProvider(docsDir.path);
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    if (await docsDir.exists()) {
      await docsDir.delete(recursive: true);
    }
  });

  test('pickBrandingImage prefers API url then local file then fallback', () {
    expect(
      pickBrandingImage(
        apiUrl: 'https://cdn.example/me.jpg',
        localPath: '/tmp/local.jpg',
        fallbackAsset: 'assets/dummy.jpg',
      ),
      'https://cdn.example/me.jpg',
    );
    expect(
      pickBrandingImage(
        localPath: '/tmp/local.jpg',
        fallbackAsset: 'assets/dummy.jpg',
      ),
      '/tmp/local.jpg',
    );
    expect(
      pickBrandingImage(fallbackAsset: 'assets/dummy.jpg'),
      'assets/dummy.jpg',
    );
    expect(pickBrandingImage(), isNull);
  });

  test('persistDurable copies a temp profile photo into app documents', () async {
    final source = File('${docsDir.path}/picked.jpg');
    await source.writeAsBytes(const [1, 2, 3, 4]);
    final prefs = await SharedPreferences.getInstance();
    final store = VendorBrandingLocalStore(prefs);

    final paths = await store.persistDurable(
      VendorBrandingPaths(profileImagePath: source.path),
    );

    expect(paths.profileImagePath, isNotNull);
    expect(paths.profileImagePath, isNot(source.path));
    expect(await File(paths.profileImagePath!).exists(), isTrue);
    expect(
      await File(paths.profileImagePath!).readAsBytes(),
      const [1, 2, 3, 4],
    );
  });
}
