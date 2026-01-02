import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeStorage {
  static const _storage = FlutterSecureStorage();
  static const _themeKey = 'app_theme_mode';

  /// Save theme mode
  static Future<void> saveThemeMode(ThemeMode mode) async {
    String value;
    switch (mode) {
      case ThemeMode.light:
        value = 'light';
        break;
      case ThemeMode.dark:
        value = 'dark';
        break;
      case ThemeMode.system:
      default:
        value = 'system';
        break;
    }
    await _storage.write(key: _themeKey, value: value);
  }

  /// Load saved theme mode
  static Future<ThemeMode> loadThemeMode() async {
    final value = await _storage.read(key: _themeKey);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}

