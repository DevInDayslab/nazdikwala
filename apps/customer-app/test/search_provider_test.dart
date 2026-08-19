import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/search/application/search_provider.dart';
import 'package:customer_app/features/search/data/search_local_store.dart';
import 'package:customer_app/features/search/data/search_mock_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> prefsWith({
    Map<String, Object> values = const {},
  }) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    for (final entry in values.entries) {
      final value = entry.value;
      if (value is List<String>) {
        await prefs.setStringList(entry.key, value);
      }
    }
    return prefs;
  }

  ProviderContainer containerWith(SharedPreferences prefs) {
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('uses seed recents when nothing has been saved yet', () async {
    final prefs = await prefsWith();
    final container = containerWith(prefs);

    expect(
      container.read(searchProvider).recentSearches,
      SearchMockData.recentSearches,
    );
    expect(container.read(searchProvider).hasActiveQuery, isFalse);
  });

  test('submit prepends a query and persists recents', () async {
    final prefs = await prefsWith();
    final firstSession = containerWith(prefs);

    await firstSession.read(searchProvider.notifier).submit('iPhone 15');

    expect(firstSession.read(searchProvider).activeQuery, 'iPhone 15');
    expect(firstSession.read(searchProvider).recentSearches.first, 'iPhone 15');

    final secondSession = containerWith(prefs);
    expect(
      secondSession.read(searchProvider).recentSearches.first,
      'iPhone 15',
    );
    expect(secondSession.read(searchProvider).activeQuery, isEmpty);
  });

  test('submit moves a duplicate recent to the front', () async {
    final prefs = await prefsWith();
    final container = containerWith(prefs);
    final notifier = container.read(searchProvider.notifier);

    await notifier.submit('Fresh Mart');
    await notifier.submit('AC repair');
    await notifier.submit('fresh mart');

    expect(container.read(searchProvider).recentSearches.take(2).toList(), [
      'fresh mart',
      'AC repair',
    ]);
  });

  test('clear recents is remembered in a later session', () async {
    final prefs = await prefsWith();
    final firstSession = containerWith(prefs);

    await firstSession.read(searchProvider.notifier).clearRecents();
    expect(firstSession.read(searchProvider).recentSearches, isEmpty);

    final secondSession = containerWith(prefs);
    expect(secondSession.read(searchProvider).recentSearches, isEmpty);
  });

  test('rememberRecent saves recents without activating a query', () async {
    final prefs = await prefsWith();
    final container = containerWith(prefs);

    await container.read(searchProvider.notifier).rememberRecent('Fresh Mart');

    expect(container.read(searchProvider).recentSearches.first, 'Fresh Mart');
    expect(container.read(searchProvider).hasActiveQuery, isFalse);
  });

  test('removeRecent drops one item and keeps the rest', () async {
    final prefs = await prefsWith(
      values: {
        searchRecentStorageKey: ['Shiv Electronics', 'Punjabi Dhaba'],
      },
    );
    final container = containerWith(prefs);

    await container
        .read(searchProvider.notifier)
        .removeRecent('Shiv Electronics');

    expect(container.read(searchProvider).recentSearches, ['Punjabi Dhaba']);
  });
}
