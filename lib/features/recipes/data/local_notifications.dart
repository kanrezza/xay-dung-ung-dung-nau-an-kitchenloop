import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Khởi tạo thông báo cục bộ dùng chung cho hẹn giờ nấu ăn và nhắc bếp mỗi ngày.

/// Thông báo cục bộ chỉ chạy trên Android và iOS.
bool get localNotificationsSupported =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

Future<void>? _init;

/// Khởi tạo plugin một lần (plugin là một thể hiện duy nhất). Không tự xin quyền lúc khởi tạo.
Future<void> initLocalNotifications(FlutterLocalNotificationsPlugin plugin) => _init ??= _initialize(plugin);

Future<void> _initialize(FlutterLocalNotificationsPlugin plugin) async {
  tzdata.initializeTimeZones();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );
}

/// Báo đúng giờ nếu máy cho phép báo thức chính xác (Android 13+ dùng USE_EXACT_ALARM đã khai báo),
/// không thì lịch gần đúng (Android có thể dời tới khoảng một tiếng). iOS luôn đúng giờ.
Future<AndroidScheduleMode> bestScheduleMode(FlutterLocalNotificationsPlugin plugin) async {
  if (defaultTargetPlatform != TargetPlatform.android) return AndroidScheduleMode.exactAllowWhileIdle;
  final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  final canExact = await android?.canScheduleExactNotifications() ?? false;
  return canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
}

/// Xin quyền hiện thông báo; `false` nếu người dùng từ chối hoặc nền tảng không hỗ trợ.
Future<bool> requestNotificationPermission(FlutterLocalNotificationsPlugin plugin) async {
  if (!localNotificationsSupported) return false;
  await initLocalNotifications(plugin);
  if (defaultTargetPlatform == TargetPlatform.android) {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }
  final ios = plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
  return await ios?.requestPermissions(alert: true, sound: true) ?? false;
}
