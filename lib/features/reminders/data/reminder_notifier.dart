import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../recipes/data/local_notifications.dart';
import '../domain/daily_reminder.dart';

/// Cổng hẹn lời nhắc bếp. Tách thành giao diện để provider test được bằng bản giả.
abstract class ReminderNotifier {
  /// Xin quyền thông báo; `false` nếu người dùng từ chối.
  Future<bool> requestPermission();

  /// Huỷ các lời nhắc đã hẹn rồi hẹn [reminders] (tối đa [reminderDaysAhead] lời nhắc).
  Future<void> replaceAll(List<ScheduledReminder> reminders);

  /// Huỷ mọi lời nhắc bếp đã hẹn (không đụng tới hẹn giờ của chế độ nấu).
  Future<void> cancelAll();
}

/// Bản thật: thông báo cục bộ, kênh riêng, mã cố định 7301–7303.
///
/// Hẹn giờ chế độ nấu dùng mã theo số giây kể từ 1970 (khoảng 1,7 tỉ) nên không trùng. Báo đúng giờ như
/// hẹn giờ nấu khi máy cho phép (lịch gần đúng có thể bị Android dời tới một tiếng).
class LocalReminderNotifier implements ReminderNotifier {
  LocalReminderNotifier({FlutterLocalNotificationsPlugin? plugin}) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const firstId = 7301;
  static const _channelId = 'daily_reminder';

  static NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Nhắc bếp mỗi ngày',
          channelDescription: 'Đồ sắp hết hạn và món đã lên thực đơn',
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
      );

  @override
  Future<bool> requestPermission() => requestNotificationPermission(_plugin);

  Future<void> _cancelIds() async {
    for (var i = 0; i < reminderDaysAhead; i++) {
      await _plugin.cancel(id: firstId + i);
    }
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async {
    if (!localNotificationsSupported) return;
    await initLocalNotifications(_plugin);
    await _cancelIds();
    final mode = await bestScheduleMode(_plugin);
    final now = DateTime.now();
    var i = 0;
    for (final r in reminders.take(reminderDaysAhead)) {
      if (!r.at.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: firstId + i++,
        title: r.title,
        body: r.body,
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: _details(r.body),
        androidScheduleMode: mode,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!localNotificationsSupported) return;
    await initLocalNotifications(_plugin);
    await _cancelIds();
  }
}
