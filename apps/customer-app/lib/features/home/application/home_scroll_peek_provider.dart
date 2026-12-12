import 'package:flutter_riverpod/flutter_riverpod.dart';

final homeScrollCartPeekProvider =
    NotifierProvider<HomeScrollCartPeekNotifier, bool>(
      HomeScrollCartPeekNotifier.new,
    );

/// Cart peek on home is revealed only after the user scrolls down the feed.
class HomeScrollCartPeekNotifier extends Notifier<bool> {
  static const _revealOffset = 36.0;
  static const _hideOffset = 12.0;
  static const _scrollUpHideDelta = 6.0;

  double _lastOffset = 0;

  @override
  bool build() => false;

  void onScroll(double offset) {
    if (offset <= _hideOffset) {
      if (state) state = false;
      _lastOffset = offset;
      return;
    }

    final delta = offset - _lastOffset;
    _lastOffset = offset;

    if (delta > 0 && offset >= _revealOffset) {
      if (!state) state = true;
      return;
    }
    if (delta < -_scrollUpHideDelta && state) {
      state = false;
    }
  }

  void reset() {
    _lastOffset = 0;
    if (state) state = false;
  }
}
