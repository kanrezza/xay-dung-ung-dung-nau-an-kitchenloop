import 'package:shared_preferences/shared_preferences.dart';

import '../domain/daily_reminder.dart';

/// Cài đặt nhắc bếp của một tài khoản trên máy này.
class ReminderSettings {
  const ReminderSettings({this.enabled = false, this.minutes = defaultReminderMinutes});

  final bool enabled;

  /// Giờ nhắc, tính bằng phút trong ngày (0–1439).
  final int minutes;
}

abstract class ReminderPrefs {
  Future<ReminderSettings> load(String uid);
  Future<void> save(String uid, ReminderSettings settings);
}

/// Lưu bằng `shared_preferences`, khoá theo tài khoản để máy dùng chung không lẫn cài đặt.
class SharedReminderPrefs implements ReminderPrefs {
  static String _enabledKey(String uid) => 'reminder.enabled.$uid';
  static String _minutesKey(String uid) => 'reminder.minutes.$uid';

  @override
  Future<ReminderSettings> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final minutes = prefs.getInt(_minutesKey(uid));
    return ReminderSettings(
      enabled: prefs.getBool(_enabledKey(uid)) ?? false,
      minutes: minutes != null && minutes >= 0 && minutes < 24 * 60 ? minutes : defaultReminderMinutes,
    );
  }

  @override
  Future<void> save(String uid, ReminderSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey(uid), settings.enabled);
    await prefs.setInt(_minutesKey(uid), settings.minutes);
  }
}
