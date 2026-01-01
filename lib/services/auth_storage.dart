import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const _storage = FlutterSecureStorage();

  // Keys
  static const _keyActiveSession = 'active_session';
  static const _keySavedAccounts = 'saved_accounts';

  /// Save active session (token/cookie) for auto-login
  static Future<void> saveActiveSession({
    required String site,
    required String username,
    required String cookie,
  }) async {
    final session = {
      'site': site,
      'username': username,
      'cookie': cookie,
      'savedAt': DateTime.now().toIso8601String(),
    };
    await _storage.write(key: _keyActiveSession, value: jsonEncode(session));
  }

  /// Get active session
  static Future<Map<String, dynamic>?> getActiveSession() async {
    final data = await _storage.read(key: _keyActiveSession);
    if (data == null) return null;
    try {
      return jsonDecode(data) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Clear active session (logout)
  static Future<void> clearActiveSession() async {
    await _storage.delete(key: _keyActiveSession);
  }

  /// Save account for "Remember me" feature
  static Future<void> saveAccount({
    required String site,
    required String username,
    required String password,
  }) async {
    final accounts = await getSavedAccounts();

    // Remove existing account with same site
    accounts.removeWhere((a) => a['site'] == site);

    // Add new account
    accounts.add({
      'site': site,
      'username': username,
      'password': password,
    });

    await _storage.write(key: _keySavedAccounts, value: jsonEncode(accounts));
  }

  /// Get all saved accounts
  static Future<List<Map<String, dynamic>>> getSavedAccounts() async {
    final data = await _storage.read(key: _keySavedAccounts);
    if (data == null) return [];
    try {
      final list = jsonDecode(data) as List;
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Get account by site
  static Future<Map<String, dynamic>?> getAccountBySite(String site) async {
    final accounts = await getSavedAccounts();
    for (final account in accounts) {
      if (account['site'] == site) {
        return account;
      }
    }
    return null;
  }

  /// Delete saved account
  static Future<void> deleteAccount(String site) async {
    final accounts = await getSavedAccounts();
    accounts.removeWhere((a) => a['site'] == site);
    await _storage.write(key: _keySavedAccounts, value: jsonEncode(accounts));
  }

  /// Clear all data
  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}

