import 'package:shared_preferences/shared_preferences.dart';

class ReadStateStorage {
  static const _key = 'notice_read_ids';

  Future<Set<String>> getReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.toSet();
  }

  Future<void> setRead(String id, bool isRead) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_key) ?? []).toSet();
    if (isRead) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await prefs.setStringList(_key, ids.toList());
  }

  Future<void> setAllRead(Iterable<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_key) ?? []).toSet();
    current.addAll(ids);
    await prefs.setStringList(_key, current.toList());
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
