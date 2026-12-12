import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Events the user hearted, kept on this device.
/// ponytail: move to the profile API once it can save events.
final savedEventsProvider = NotifierProvider<SavedEvents, Set<String>>(
  SavedEvents.new,
);

class SavedEvents extends Notifier<Set<String>> {
  static const _key = 'saved_event_ids';

  @override
  Set<String> build() {
    _load();
    return const {};
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = {...?prefs.getStringList(_key), ...state};
  }

  Future<void> toggle(String id) async {
    state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, state.toList());
  }
}
