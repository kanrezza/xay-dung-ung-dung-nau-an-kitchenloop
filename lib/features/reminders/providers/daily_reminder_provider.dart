import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../pantry/models/pantry_item.dart';
import '../../planner/models/week_plan.dart';
import '../../recipes/models/recipe.dart';
import '../data/reminder_notifier.dart';
import '../data/reminder_prefs.dart';
import '../domain/daily_reminder.dart';

/// Đổi nội dung nhắc thành tiêu đề và nội dung theo ngôn ngữ đang chọn.
typedef ReminderTextBuilder = ({String title, String body}) Function(DailyReminder reminder);

/// Nhắc bếp mỗi ngày (spec 013): bật/tắt, giờ nhắc, soạn và hẹn lại lời nhắc cho 3 ngày tới.
///
/// Dữ liệu (tủ lạnh, thực đơn tuần này, sổ công thức) được đưa vào qua [attach]; nhiều thay đổi liền nhau
/// được gộp lại (chờ [debounce]) rồi mới hẹn lại. Lời nhắc không đổi thì không gọi lại hệ thống.
class DailyReminderProvider extends ChangeNotifier with WidgetsBindingObserver {
  DailyReminderProvider({
    required ReminderNotifier notifier,
    required ReminderPrefs prefs,
    required String? Function() uid,
    required ReminderTextBuilder text,
    DateTime Function()? now,
    Duration debounce = const Duration(seconds: 2),
    bool observeLifecycle = true,
  })  : _notifier = notifier,
        _prefs = prefs,
        _uid = uid,
        _text = text,
        _now = now ?? DateTime.now,
        _debounce = debounce,
        _observing = observeLifecycle {
    if (_observing) WidgetsBinding.instance.addObserver(this);
  }

  final ReminderNotifier _notifier;
  final ReminderPrefs _prefs;
  final String? Function() _uid;
  final ReminderTextBuilder _text;
  final DateTime Function() _now;
  final Duration _debounce;
  final bool _observing;

  bool _enabled = false;
  int _minutes = defaultReminderMinutes;
  bool _busy = false;

  bool _uidChecked = false;
  String? _settingsUid;
  bool _settingsLoaded = false;
  Future<void>? _loading;

  List<PantryItem>? _pantry;
  WeekPlan? _week;
  List<Recipe> _recipes = const [];
  String? _locale;

  List<ScheduledReminder> _scheduled = const [];

  /// Hệ thống có thể đang giữ lời nhắc của app (cần huỷ khi tắt).
  bool _hasScheduled = false;

  /// [_scheduled] đúng với những gì hệ thống đang giữ (so sánh để khỏi hẹn lại khi không đổi).
  bool _scheduledValid = false;
  Timer? _timer;
  Future<void> _queue = Future.value();
  bool _disposed = false;

  bool get enabled => _enabled;

  /// Giờ nhắc, phút trong ngày.
  int get minutes => _minutes;

  /// Đang chờ người dùng trả lời hộp xin quyền.
  bool get busy => _busy;

  /// Các lời nhắc đã hẹn gần nhất.
  List<ScheduledReminder> get scheduled => _scheduled;

  /// Nhận dữ liệu mới nhất. [pantryReady] = tủ lạnh đã tải xong lần đầu (chưa xong thì chưa hẹn).
  void attach({
    required bool pantryReady,
    required List<PantryItem> pantry,
    required WeekPlan week,
    required List<Recipe> recipes,
  }) {
    _pantry = pantryReady ? pantry : null;
    _week = week;
    _recipes = recipes;
    _syncUid();
    _scheduleSoon();
  }

  /// Ngôn ngữ của app đổi thì soạn lại chữ của lời nhắc.
  void setLocale(String code) {
    if (_locale == code) return;
    final first = _locale == null;
    _locale = code;
    if (!first) _scheduleSoon();
  }

  /// Đăng xuất đã huỷ mọi thông báo của app: quên lời nhắc đã hẹn và đọc lại cài đặt ở lần sau.
  void forgetScheduled() {
    _uidChecked = false;
    _hasScheduled = false;
    _scheduledValid = false;
    _scheduled = const [];
  }

  /// Bật/tắt. Bật thì xin quyền thông báo trước; trả về `false` nếu bị từ chối.
  Future<bool> setEnabled(bool on) async {
    _syncUid();
    if (_loading != null) await _loading;
    final uid = _settingsUid;
    if (uid == null) return false;
    if (on == _enabled) return true;
    if (on) {
      _busy = true;
      _notify();
      var granted = false;
      try {
        granted = await _notifier.requestPermission();
      } catch (_) {}
      _busy = false;
      if (!granted) {
        _notify();
        return false;
      }
    }
    _enabled = on;
    _notify();
    await _save(uid);
    await rescheduleNow();
    return true;
  }

  /// Đổi giờ nhắc (phút trong ngày) rồi hẹn lại.
  Future<void> setMinutes(int minutes) async {
    if (minutes < 0 || minutes >= 24 * 60 || minutes == _minutes) return;
    _syncUid();
    if (_loading != null) await _loading;
    final uid = _settingsUid;
    if (uid == null) return;
    _minutes = minutes;
    _notify();
    await _save(uid);
    await rescheduleNow();
  }

  Future<void> _save(String uid) async {
    try {
      await _prefs.save(uid, ReminderSettings(enabled: _enabled, minutes: _minutes));
    } catch (_) {}
  }

  /// Đọc cài đặt khi tài khoản đổi (đăng nhập, đăng xuất, đổi tài khoản).
  void _syncUid() {
    final uid = _uid();
    if (_uidChecked && uid == _settingsUid) return;
    _uidChecked = true;
    _settingsUid = uid;
    _settingsLoaded = false;
    _enabled = false;
    _minutes = defaultReminderMinutes;
    _scheduledValid = false;
    if (uid == null) {
      _loading = null;
      return;
    }
    late final Future<void> loading;
    loading = _prefs.load(uid).then<void>((s) {
      if (_disposed || _settingsUid != uid) return;
      _enabled = s.enabled;
      _minutes = s.minutes;
    }, onError: (Object _) {}).whenComplete(() {
      if (_disposed || _settingsUid != uid) return;
      _settingsLoaded = true;
      if (identical(_loading, loading)) _loading = null;
      _notify();
      _scheduleSoon();
    });
    _loading = loading;
  }

  void _scheduleSoon() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      _timer = null;
      rescheduleNow();
    });
  }

  /// Soạn và hẹn lại ngay (lần lượt, không chạy chồng nhau).
  Future<void> rescheduleNow() {
    _timer?.cancel();
    _timer = null;
    return _queue = _queue.then((_) => _reschedule()).catchError((Object _) {});
  }

  Future<void> _reschedule() async {
    if (_disposed) return;
    _syncUid();
    if (_loading != null) return; // đọc xong cài đặt sẽ tự hẹn lại
    if (_settingsUid == null || !_settingsLoaded || !_enabled) {
      if (_hasScheduled) await _notifier.cancelAll();
      _hasScheduled = false;
      _scheduled = const [];
      _scheduledValid = true;
      return;
    }
    final pantry = _pantry, week = _week;
    if (pantry == null || week == null) return;

    final next = <ScheduledReminder>[];
    for (final at in reminderTimes(_now(), _minutes)) {
      final r = composeReminder(day: at, minutes: _minutes, pantry: pantry, meals: mealsOn(week, at), recipes: _recipes);
      if (r == null) continue;
      final t = _text(r);
      next.add(ScheduledReminder(at: at, title: t.title, body: t.body));
    }
    if (_scheduledValid && listEquals(next, _scheduled)) return;
    _scheduled = next;
    _hasScheduled = true;
    _scheduledValid = false;
    await _notifier.replaceAll(next);
    _scheduledValid = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Mở lại app (có thể đã sang ngày mới): soạn lại cho 3 ngày tới.
    if (state == AppLifecycleState.resumed) _scheduleSoon();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
