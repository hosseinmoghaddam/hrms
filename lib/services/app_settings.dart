import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppSettings {
  static const _storage = FlutterSecureStorage();

  // Keys
  static const _reuseTimerSettingsKey = 'reuse_timer_settings';
  static const _lastProjectKey = 'last_timer_project';
  static const _lastTaskKey = 'last_timer_task';
  static const _lastActivityTypeKey = 'last_timer_activity_type';
  static const _notificationEnabledKey = 'notification_enabled';

  /// Save notification enabled preference
  static Future<void> setNotificationEnabled(bool value) async {
    await _storage.write(key: _notificationEnabledKey, value: value.toString());
  }

  /// Load notification enabled preference
  static Future<bool> getNotificationEnabled() async {
    final value = await _storage.read(key: _notificationEnabledKey);
    // Default to true if not set
    return value == null || value == 'true';
  }

  /// Save reuse timer settings preference
  static Future<void> setReuseTimerSettings(bool value) async {
    await _storage.write(key: _reuseTimerSettingsKey, value: value.toString());
  }

  /// Load reuse timer settings preference
  static Future<bool> getReuseTimerSettings() async {
    final value = await _storage.read(key: _reuseTimerSettingsKey);
    return value == 'true';
  }

  /// Save last timer settings
  static Future<void> saveLastTimerSettings({
    String? project,
    String? task,
    String? activityType,
  }) async {
    if (project != null) {
      await _storage.write(key: _lastProjectKey, value: project);
    }
    if (task != null) {
      await _storage.write(key: _lastTaskKey, value: task);
    }
    if (activityType != null) {
      await _storage.write(key: _lastActivityTypeKey, value: activityType);
    }
  }

  /// Load last timer settings
  static Future<Map<String, String?>> getLastTimerSettings() async {
    final project = await _storage.read(key: _lastProjectKey);
    final task = await _storage.read(key: _lastTaskKey);
    final activityType = await _storage.read(key: _lastActivityTypeKey);

    return {
      'project': project,
      'task': task,
      'activityType': activityType,
    };
  }

  /// Clear last timer settings
  static Future<void> clearLastTimerSettings() async {
    await _storage.delete(key: _lastProjectKey);
    await _storage.delete(key: _lastTaskKey);
    await _storage.delete(key: _lastActivityTypeKey);
  }
}

