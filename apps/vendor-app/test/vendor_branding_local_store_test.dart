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

  test(
    'pickBrandingImage prefers an existing local file over API url',
    () async {
      final local = File('${docsDir.path}/me.jpg');
      await local.writeAsBytes(const [1, 2, 3]);

      expect(
        pickBrandingImage(
          apiUrl: 'https://cdn.example/me.jpg',
          localPath: local.path,
          fallbackAsset: 'assets/dummy.jpg',
        ),
        local.path,
      );
    },
  );

  test('pickBrandingImage uses API url when local file is missing', () {
    expect(
      pickBrandingImage(
        apiUrl: 'https://cdn.example/me.jpg',
        localPath: '/tmp/missing.jpg',
        fallbackAsset: 'assets/dummy.jpg',
      ),
      'https://cdn.example/me.jpg',
    );
    expect(
      pickBrandingImage(fallbackAsset: 'assets/dummy.jpg'),
      'assets/dummy.jpg',
    );
    expect(pickBrandingImage(), isNull);
  });

  test('persistDurable marks cover pending when banner changes', () async {
    final source = File('${docsDir.path}/banner.jpg');
    await source.writeAsBytes(const [1, 2, 3, 4]);
    final prefs = await SharedPreferences.getInstance();
    final store = VendorBrandingLocalStore(prefs);

    await store.persistDurable(VendorBrandingPaths(coverImagePath: source.path));
    final state = await store.readState();
    expect(state.coverPendingUpload, isTrue);
    expect(state.profilePendingUpload, isFalse);
  });

  test('persistDurable marks profile pending when file changes', () async {
    final source = File('${docsDir.path}/picked.jpg');
    await source.writeAsBytes(const [1, 2, 3, 4]);
    final prefs = await SharedPreferences.getInstance();
    final store = VendorBrandingLocalStore(prefs);

    await store.persistDurable(
      VendorBrandingPaths(profileImagePath: source.path),
    );
    final state = await store.readState();
    expect(state.profilePendingUpload, isTrue);
    expect(state.coverPendingUpload, isFalse);
  });

  test('markSlotSynced clears pending without removing paths', () async {
    final source = File('${docsDir.path}/picked.jpg');
    await source.writeAsBytes(const [1, 2, 3, 4]);
    final prefs = await SharedPreferences.getInstance();
    final store = VendorBrandingLocalStore(prefs);

    await store.persistDurable(
      VendorBrandingPaths(profileImagePath: source.path),
    );
    await store.markSlotSynced(VendorBrandingSlot.profile);

    final state = await store.readState();
    expect(state.profilePendingUpload, isFalse);
    expect(state.profileImagePath, isNotNull);
  });

  test(
    'persistDurable copies a temp profile photo into app documents',
    () async {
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
      expect(await File(paths.profileImagePath!).readAsBytes(), const [
        1,
        2,
        3,
        4,
      ]);
    },
  );

  test('persistDurable keeps existing file if incoming path is gone', () async {
    final source = File('${docsDir.path}/picked.jpg');
    await source.writeAsBytes(const [9, 8, 7]);
    final prefs = await SharedPreferences.getInstance();
    final store = VendorBrandingLocalStore(prefs);

    final first = await store.persistDurable(
      VendorBrandingPaths(profileImagePath: source.path),
    );
    expect(first.profileImagePath, isNotNull);

    final second = await store.persistDurable(
      VendorBrandingPaths(profileImagePath: '${docsDir.path}/missing.jpg'),
    );
    expect(second.profileImagePath, first.profileImagePath);
    expect(await File(second.profileImagePath!).exists(), isTrue);
  });

  test('read recovers durable files after prefs are cleared', () async {
    final source = File('${docsDir.path}/picked.jpg');
    await source.writeAsBytes(const [5, 6, 7, 8]);
    final prefs = await SharedPreferences.getInstance();
    final store = VendorBrandingLocalStore(prefs);

    final saved = await store.persistDurable(
      VendorBrandingPaths(profileImagePath: source.path),
    );
    expect(saved.profileImagePath, isNotNull);
    await store.clear();

    final recovered = await store.read();
    expect(recovered.profileImagePath, isNotNull);
    expect(await File(recovered.profileImagePath!).exists(), isTrue);
    expect(await File(recovered.profileImagePath!).readAsBytes(), const [
      5,
      6,
      7,
      8,
    ]);
  });
}
