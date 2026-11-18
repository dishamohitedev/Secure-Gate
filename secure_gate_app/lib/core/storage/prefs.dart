import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env.dart';

class Prefs {
  static const _keyThemeMode = 'pref_theme_mode';
  static const _keyLocale = 'pref_locale';
  static const _keyBiometric = 'pref_biometric_enabled';
  static const _keyDemoMode = 'pref_demo_mode';
  static const _keyServerUrl = 'pref_server_url';
  static const _keyFavVendors = 'pref_fav_vendors';

  final SharedPreferences _prefs;

  Prefs(this._prefs);

  ThemeMode get themeMode {
    final val = _prefs.getString(_keyThemeMode);
    switch (val) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final str = mode == ThemeMode.light
        ? 'light'
        : (mode == ThemeMode.dark ? 'dark' : 'system');
    await _prefs.setString(_keyThemeMode, str);
  }

  Locale? get locale {
    final code = _prefs.getString(_keyLocale);
    if (code == null || code.isEmpty) return null;
    return Locale(code);
  }

  Future<void> setLocale(Locale? loc) async {
    if (loc == null) {
      await _prefs.remove(_keyLocale);
    } else {
      await _prefs.setString(_keyLocale, loc.languageCode);
    }
  }

  bool get biometricEnabled => _prefs.getBool(_keyBiometric) ?? false;

  Future<void> setBiometricEnabled(bool val) async {
    await _prefs.setBool(_keyBiometric, val);
  }

  bool get demoMode => _prefs.getBool(_keyDemoMode) ?? false;

  Future<void> setDemoMode(bool val) async {
    await _prefs.setBool(_keyDemoMode, val);
  }

  String get serverUrl => _prefs.getString(_keyServerUrl) ?? Env.defaultBaseUrl;

  Future<void> setServerUrl(String url) async {
    await _prefs.setString(_keyServerUrl, url.trim());
  }

  List<String> get favoriteVendors =>
      _prefs.getStringList(_keyFavVendors) ?? <String>[];

  Future<void> toggleFavoriteVendor(String vendorId) async {
    final list = List<String>.from(favoriteVendors);
    if (list.contains(vendorId)) {
      list.remove(vendorId);
    } else {
      list.add(vendorId);
    }
    await _prefs.setStringList(_keyFavVendors, list);
  }
}
