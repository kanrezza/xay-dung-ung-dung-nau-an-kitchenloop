import 'dart:convert';
import 'dart:io';

import 'package:btl_ltdd/features/reminders/data/reminder_notifier.dart';
import 'package:btl_ltdd/features/reminders/data/reminder_prefs.dart';
import 'package:btl_ltdd/features/reminders/domain/daily_reminder.dart';

/// Bản giả của cổng hẹn lời nhắc: ghi lại mọi lần gọi.
class FakeReminderNotifier implements ReminderNotifier {
  FakeReminderNotifier({this.granted = true});

  bool granted;
  int permissionRequests = 0;
  int cancels = 0;
  final List<List<ScheduledReminder>> replaced = [];

  List<ScheduledReminder> get last => replaced.isEmpty ? const [] : replaced.last;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async => replaced.add(List.of(reminders));

  @override
  Future<void> cancelAll() async => cancels++;
}

/// Cài đặt nhắc lưu trong bộ nhớ.
class MemoryReminderPrefs implements ReminderPrefs {
  final Map<String, ReminderSettings> data = {};

  @override
  Future<ReminderSettings> load(String uid) async => data[uid] ?? const ReminderSettings();

  @override
  Future<void> save(String uid, ReminderSettings settings) async => data[uid] = settings;
}

/// Dịch bằng chính file `assets/langs/<lang>.json` (thay `{}` lần lượt bằng tham số), để test kiểm
/// được cả khoá dịch lẫn câu chữ mà không cần dựng giao diện.
String Function(String key, List<String> args) fileTranslator(String lang) {
  final root = jsonDecode(File('assets/langs/$lang.json').readAsStringSync()) as Map<String, dynamic>;
  return (key, args) {
    Object? node = root;
    for (final part in key.split('.')) {
      node = (node as Map<String, dynamic>)[part];
    }
    if (node is! String) throw StateError('Thiếu khoá dịch $key');
    var out = node;
    for (final a in args) {
      out = out.replaceFirst('{}', a);
    }
    return out;
  };
}
