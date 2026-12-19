import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around [SharedPreferences] that stores JSON documents and
/// tolerates corrupted data.
class LocalStorage {
  LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStorage> create() async => LocalStorage(await SharedPreferences.getInstance());

  /// Returns the decoded JSON object stored under [key], or `null` when
  /// missing or unreadable (corrupted entries are removed).
  Map<String, dynamic>? readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (e) {
      debugPrint('LocalStorage: failed to decode "$key": $e');
    }
    _prefs.remove(key);
    return null;
  }

  List<dynamic>? readJsonList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded;
    } catch (e) {
      debugPrint('LocalStorage: failed to decode "$key": $e');
    }
    _prefs.remove(key);
    return null;
  }

  Future<void> writeJson(String key, Object value) async {
    try {
      await _prefs.setString(key, jsonEncode(value));
    } catch (e) {
      debugPrint('LocalStorage: failed to write "$key": $e');
    }
  }

  Future<void> remove(String key) => _prefs.remove(key);
}
