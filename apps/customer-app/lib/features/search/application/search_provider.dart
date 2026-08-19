import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/search_local_store.dart';
import '../data/search_mock_data.dart';

const searchRecentLimit = 8;

class SearchState {
  const SearchState({this.activeQuery = '', this.recentSearches = const []});

  final String activeQuery;
  final List<String> recentSearches;

  bool get hasActiveQuery => activeQuery.trim().isNotEmpty;

  SearchState copyWith({String? activeQuery, List<String>? recentSearches}) {
    return SearchState(
      activeQuery: activeQuery ?? this.activeQuery,
      recentSearches: recentSearches ?? this.recentSearches,
    );
  }
}

class SearchNotifier extends Notifier<SearchState> {
  SearchLocalStore get _store => ref.read(searchLocalStoreProvider);

  @override
  SearchState build() {
    final stored = _store.loadRecent();
    return SearchState(recentSearches: stored ?? SearchMockData.recentSearches);
  }

  List<String> _recentsWith(String trimmed) {
    return [
      trimmed,
      ...state.recentSearches.where(
        (item) => item.toLowerCase() != trimmed.toLowerCase(),
      ),
    ].take(searchRecentLimit).toList();
  }

  Future<void> submit(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return clearQuery();
    }

    final recents = _recentsWith(trimmed);
    state = state.copyWith(activeQuery: trimmed, recentSearches: recents);
    return _store.saveRecent(recents);
  }

  Future<void> rememberRecent(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return Future.value();
    }

    final recents = _recentsWith(trimmed);
    state = state.copyWith(recentSearches: recents);
    return _store.saveRecent(recents);
  }

  Future<void> clearQuery() {
    state = state.copyWith(activeQuery: '');
    return Future.value();
  }

  Future<void> removeRecent(String query) {
    final recents = state.recentSearches
        .where((item) => item.toLowerCase() != query.toLowerCase())
        .toList();
    state = state.copyWith(recentSearches: recents);
    return _store.saveRecent(recents);
  }

  Future<void> clearRecents() {
    state = state.copyWith(recentSearches: const []);
    return _store.saveRecent(const []);
  }
}

final searchProvider = NotifierProvider<SearchNotifier, SearchState>(
  SearchNotifier.new,
);
