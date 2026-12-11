import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';
import 'package:btl_ltdd/features/planner/models/week_plan.dart';
import 'package:btl_ltdd/features/recipes/models/ingredient.dart';
import 'package:btl_ltdd/features/reminders/data/reminder_prefs.dart';
import 'package:btl_ltdd/features/reminders/domain/daily_reminder.dart';
import 'package:btl_ltdd/features/reminders/providers/daily_reminder_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/reminder_fakes.dart';

PantryItem item(String name, {DateTime? exp}) => PantryItem(ingredient: Ingredient(id: name, name: name), expiresOn: exp);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Thứ 5, 10/12/2026, 9:00 → lời nhắc 17:00 hôm nay, mai, ngày kia.
  final now = DateTime(2026, 12, 10, 9);
  // Tối thứ 7 (12/12) đã lên Thịt kho trứng.
  final week = WeekPlan(weekStart: DateTime(2026, 12, 7), entries: const [
    MealEntry(id: 'e', day: 5, slot: MealSlot.dinner, recipeId: 'tk', title: 'Thịt kho trứng', servings: 2),
  ]);

  late FakeReminderNotifier notifier;
  late MemoryReminderPrefs prefs;
  late String? uid;
  late DailyReminderProvider p;

  DailyReminderProvider build() => DailyReminderProvider(
        notifier: notifier,
        prefs: prefs,
        uid: () => uid,
        text: (r) => (title: r.expiring.isNotEmpty ? 'exp:${r.expiring.join(',')}' : 'plan:${r.planned?.title}', body: ''),
        now: () => now,
        debounce: Duration.zero,
        observeLifecycle: false,
      );

  /// Chờ đọc cài đặt và lần hẹn lại (gộp bằng Timer 0) chạy xong.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    await p.rescheduleNow();
  }

  void attach(List<PantryItem> pantry, {bool ready = true}) =>
      p.attach(pantryReady: ready, pantry: pantry, week: week, recipes: const []);

  setUp(() {
    notifier = FakeReminderNotifier();
    prefs = MemoryReminderPrefs();
    uid = 'alice';
    p = build();
  });

  tearDown(() => p.dispose());

  test('mặc định tắt, 17:00; tắt thì không hẹn gì và không gọi hệ thống', () async {
    attach([item('trứng', exp: DateTime(2026, 12, 11))]);
    await settle();
    expect(p.enabled, isFalse);
    expect(p.minutes, defaultReminderMinutes);
    expect(notifier.replaced, isEmpty);
    expect(notifier.cancels, 0);
  });

  test('bật: xin quyền, lưu cài đặt, hẹn 3 ngày tới', () async {
    attach([item('trứng', exp: DateTime(2026, 12, 11))]);
    await settle();
    expect(await p.setEnabled(true), isTrue);
    expect(notifier.permissionRequests, 1);
    expect(prefs.data['alice']!.enabled, isTrue);
    expect(notifier.last.map((r) => (r.at, r.title)), [
      (DateTime(2026, 12, 10, 17), 'exp:trứng'),
      (DateTime(2026, 12, 11, 17), 'exp:trứng'),
      (DateTime(2026, 12, 12, 17), 'plan:Thịt kho trứng'),
    ]);
  });

  test('bị từ chối quyền thì vẫn tắt, không lưu, không hẹn', () async {
    notifier.granted = false;
    attach(const []);
    await settle();
    expect(await p.setEnabled(true), isFalse);
    expect(p.enabled, isFalse);
    expect(prefs.data, isEmpty);
    expect(notifier.replaced, isEmpty);
  });

  test('dữ liệu không đổi thì không hẹn lại; tủ đổi thì soạn lại', () async {
    attach([item('trứng', exp: DateTime(2026, 12, 11))]);
    await settle();
    await p.setEnabled(true);
    final calls = notifier.replaced.length;
    attach([item('trứng', exp: DateTime(2026, 12, 11))]);
    await settle();
    expect(notifier.replaced.length, calls);

    attach(const []); // đã dùng hết trứng
    await settle();
    expect(notifier.last.map((r) => r.title), ['plan:Thịt kho trứng']);
  });

  test('chưa tải xong tủ lạnh thì chưa hẹn', () async {
    prefs.data['alice'] = const ReminderSettings(enabled: true);
    attach(const [], ready: false);
    await settle();
    expect(p.enabled, isTrue);
    expect(notifier.replaced, isEmpty);
    attach([item('trứng', exp: DateTime(2026, 12, 10))]);
    await settle();
    expect(notifier.last, isNotEmpty);
  });

  test('đổi giờ: đã qua giờ mới hôm nay thì bắt đầu từ mai; tắt thì huỷ', () async {
    attach([item('trứng', exp: DateTime(2026, 12, 12))]);
    await settle();
    await p.setEnabled(true);
    await p.setMinutes(8 * 60 + 30);
    expect(prefs.data['alice']!.minutes, 8 * 60 + 30);
    expect(notifier.last.map((r) => r.at), [DateTime(2026, 12, 11, 8, 30), DateTime(2026, 12, 12, 8, 30)],
        reason: '13/12 không còn gì để nhắc (trứng đã quá hạn, chưa lên món)');
    await p.setEnabled(false);
    expect(notifier.cancels, 1);
    expect(p.scheduled, isEmpty);
  });

  test('cài đặt theo tài khoản; đăng xuất thì huỷ; tài khoản khác đọc cài đặt riêng', () async {
    prefs.data['alice'] = const ReminderSettings(enabled: true, minutes: 18 * 60);
    attach([item('trứng', exp: DateTime(2026, 12, 11))]);
    await settle();
    expect(p.minutes, 18 * 60);
    expect(notifier.last, isNotEmpty);

    uid = null;
    attach(const []);
    await settle();
    expect(p.enabled, isFalse);
    expect(notifier.cancels, 1);

    uid = 'bob';
    attach([item('trứng', exp: DateTime(2026, 12, 11))]);
    await settle();
    expect(p.enabled, isFalse);
    expect(p.minutes, defaultReminderMinutes);
  });

  test('đổi ngôn ngữ thì soạn lại chữ', () async {
    var lang = 'vi';
    p.dispose();
    p = DailyReminderProvider(
      notifier: notifier,
      prefs: prefs,
      uid: () => uid,
      text: (r) => (title: '$lang:${r.expiring.join(',')}', body: ''),
      now: () => now,
      debounce: Duration.zero,
      observeLifecycle: false,
    );
    prefs.data['alice'] = const ReminderSettings(enabled: true);
    p.setLocale('vi');
    attach([item('trứng', exp: DateTime(2026, 12, 10))]);
    await settle();
    expect(notifier.last.first.title, 'vi:trứng');
    lang = 'en';
    p.setLocale('en');
    await settle();
    expect(notifier.last.first.title, 'en:trứng');
  });
}
