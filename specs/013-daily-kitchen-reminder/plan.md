# Kế hoạch: Nhắc bếp mỗi ngày

## Kiểm tra constitution

- I: soạn lời nhắc từ `PantryItem`, `MealEntry`, `Recipe`; dùng lại `daysLeft`, `matchRecipe`,
  `suggestFromPantry` của spec 011.
- II: cả bốn giai đoạn đã xong (spec 012) → đây là phần thêm, không mở giai đoạn mới.
- III: không đổi Firestore, không đổi rules; lời nhắc chỉ nằm trên máy. Đăng xuất huỷ lời nhắc.
- IV: màn hình chỉ dùng provider; plugin thông báo nằm sau giao diện `ReminderNotifier`; tab Tài khoản
  chỉ thêm một widget (< 300 dòng).
- V: unit test cho hàm soạn nội dung, chọn ngày giờ, provider (với bản giả); widget test cho dòng cài đặt.
- VI: chuỗi vi/en; dữ liệu đã có trên máy. VII: dùng lại `flutter_local_notifications` và
  `shared_preferences` sẵn có, không thêm gói.

## Thiết kế

- Thông báo: mã cố định 7301–7303 (3 ngày tới). Hẹn giờ chế độ nấu dùng mã theo giây kể từ 1970 (~1,7 tỉ)
  nên không trùng. Thời điểm tính theo giờ máy rồi đổi sang mốc UTC tuyệt đối như dịch vụ hẹn giờ cũ.
  Chế độ hẹn: đúng giờ như hẹn giờ nấu khi máy cho phép (quyền báo thức chính xác đã khai báo sẵn), không
  thì gần đúng — thử trên máy ảo thấy lịch gần đúng bị cho phép trễ tới 1 tiếng. Kênh `daily_reminder` mức
  mặc định.
- Khởi tạo plugin dùng chung một lần cho cả hẹn giờ nấu và nhắc bếp (`local_notifications.dart`).
- Provider nhận dữ liệu qua `ChangeNotifierProxyProvider3<PantryProvider, MealPlanProvider,
  RecipeListProvider, …>`, gộp nhiều thay đổi liền nhau (chờ 2 giây) rồi mới hẹn lại. Chưa tải xong tủ lạnh
  thì chưa hẹn. App quay lại từ nền cũng hẹn lại (sang ngày mới).
- Cài đặt: `shared_preferences`, khoá `reminder.enabled.<uid>`, `reminder.minutes.<uid>`.

## Mã

- `lib/features/recipes/data/local_notifications.dart` — khởi tạo plugin một lần (dùng chung).
- `lib/features/reminders/domain/daily_reminder.dart` — `DailyReminder`, `composeReminder`,
  `reminderTimes`, `mealsOn`, `relevantSlots`.
- `lib/features/reminders/data/reminder_notifier.dart` — giao diện + bản thật dùng plugin.
- `lib/features/reminders/data/reminder_prefs.dart` — cài đặt theo tài khoản.
- `lib/features/reminders/providers/daily_reminder_provider.dart` — bật/tắt, giờ, soạn và hẹn lại.
- `lib/features/reminders/view/reminder_text.dart` — đổi `DailyReminder` thành tiêu đề và nội dung (vi/en).
- `lib/features/reminders/view/reminder_tile.dart` — dòng cài đặt trong tab Tài khoản.
- Sửa: `timer_notification_service.dart` (dùng khởi tạo chung), `pantry_provider.dart` (`hasLoaded`),
  `account_screen.dart`, `main.dart`, chuỗi dịch, README.
