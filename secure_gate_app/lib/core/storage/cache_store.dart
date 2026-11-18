import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheStore {
  final SharedPreferences _prefs;

  CacheStore(this._prefs);

  Future<void> putJson(String key, dynamic data) async {
    final str = jsonEncode(data);
    await _prefs.setString('cache_$key', str);
  }

  dynamic getJson(String key) {
    final str = _prefs.getString('cache_$key');
    if (str == null) return null;
    try {
      return jsonDecode(str);
    } catch (_) {
      return null;
    }
  }

  Future<void> remove(String key) async {
    await _prefs.remove('cache_$key');
  }

  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith('cache_')).toList();
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }
}
