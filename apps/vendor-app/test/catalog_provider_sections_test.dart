import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/config/app_config.dart';
import 'package:vendor_app/features/catalog/application/catalog_provider.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moveItemToCategory updates item optimistically without API', () async {
    final prev = AppConfig.useApi;
    AppConfig.useApi = false;
    addTearDown(() => AppConfig.useApi = prev);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(catalogProvider.future);
    final notifier = container.read(catalogProvider.notifier);
    await notifier.addCategory('Beverages');
    await notifier.moveItemToCategory('parle-g', 'Beverages');

    final items = container.read(catalogProvider).asData!.value;
    final moved = items.firstWhere((item) => item.id == 'parle-g');
    expect(moved.category, 'Beverages');
  });
}
