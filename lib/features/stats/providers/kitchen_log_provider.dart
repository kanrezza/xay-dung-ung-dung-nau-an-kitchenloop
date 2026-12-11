import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../pantry/models/pantry_item.dart';
import '../../planner/domain/week.dart';
import '../../recipes/models/recipe.dart';
import '../data/kitchen_log_repository.dart';
import '../domain/cook_logic.dart';
import '../domain/week_summary.dart';
import '../models/log_entry.dart';

/// Nhật ký bếp và thống kê tuần (spec 012). Nghe một khoảng ngày từ đầu tuần đang xem tới hết tuần này,
/// nên Trang chủ (tuần này) và màn Thống kê (tuần đang xem) dùng chung một luồng dữ liệu.
class KitchenLogProvider extends ChangeNotifier {
  KitchenLogProvider({
    required KitchenLogRepository repository,
    StatsPrefs? prefs,
    DateTime Function()? now,
    String Function()? newId,
  })  : _repository = repository,
        _prefs = prefs ?? SharedStatsPrefs(),
        _now = now ?? DateTime.now,
        _newId = newId ?? (() => const Uuid().v4()) {
    _weekStart = weekStartOf(_now());
  }

  static const double defaultEatOutPrice = 35000;
  static const double maxEatOutPrice = 1000000;

  final KitchenLogRepository _repository;
  final StatsPrefs _prefs;
  final DateTime Function() _now;
  final String Function() _newId;

  late DateTime _weekStart;
  StreamSubscription<List<LogEntry>>? _sub;
  bool _listening = false;
  bool _loading = false;
  List<LogEntry> _entries = const [];
  double _eatOutPrice = defaultEatOutPrice;

  DateTime get today => dateOnly(_now());
  DateTime get thisWeek => weekStartOf(_now());
  DateTime get weekStart => _weekStart;
  bool get isThisWeek => _weekStart == thisWeek;
  bool get isLoading => _loading;
  double get eatOutPrice => _eatOutPrice;

  /// Các dòng của tuần [week], mới nhất trước.
  List<LogEntry> entriesOf(DateTime week) {
    final list = _entries.where((e) => dayIndexInWeek(week, e.day) >= 0).toList();
    list.sort((a, b) {
      final d = b.day.compareTo(a.day);
      if (d != 0) return d;
      return (b.createdAt ?? DateTime(9999)).compareTo(a.createdAt ?? DateTime(9999));
    });
    return list;
  }

  WeekSummary summaryOf(DateTime week) => summarizeWeek(entriesOf(week), week, eatOutPrice: _eatOutPrice);
  WeekSummary get viewed => summaryOf(_weekStart);
  WeekSummary get current => summaryOf(thisWeek);
  List<LogEntry> get viewedEntries => entriesOf(_weekStart);

  /// Bắt đầu nghe nhật ký (gọi khi màn hình cần).
  void ensureListening() {
    if (_listening) return;
    _listening = true;
    _subscribe();
    unawaited(_loadPrefs());
  }

  Future<void> _loadPrefs() async {
    try {
      final saved = await _prefs.loadEatOutPrice();
      if (saved != null && saved > 0 && saved != _eatOutPrice) {
        _eatOutPrice = saved;
        notifyListeners();
      }
    } catch (_) {
      // Không đọc được cài đặt trên máy: dùng giá mặc định.
    }
  }

  void _subscribe() {
    _sub?.cancel();
    _loading = true;
    final end = thisWeek.add(const Duration(days: 6));
    _sub = _repository.watchRange(_weekStart, end).listen((list) {
      _entries = list;
      _loading = false;
      notifyListeners();
    }, onError: (Object _) {
      _loading = false;
      notifyListeners();
    });
  }

  void _showWeek(DateTime week) {
    if (week.isAfter(thisWeek)) return;
    final widen = week.isBefore(_weekStart);
    _weekStart = week;
    if (_listening && widen) _subscribe();
    notifyListeners();
  }

  void previousWeek() => _showWeek(addWeeks(_weekStart, -1));
  void nextWeek() => _showWeek(addWeeks(_weekStart, 1));
  void showThisWeek() => _showWeek(thisWeek);

  Future<void> setEatOutPrice(double price) async {
    if (price <= 0 || price > maxEatOutPrice) return;
    _eatOutPrice = price;
    notifyListeners();
    try {
      await _prefs.saveEatOutPrice(price);
    } catch (_) {
      // Chỉ là cài đặt trên máy; lỗi lưu không ảnh hưởng số liệu đang xem.
    }
  }

  Future<bool> _add(LogEntry entry) async {
    _entries = [..._entries, entry];
    notifyListeners();
    try {
      await _repository.add(entry);
      return true;
    } catch (_) {
      _entries = _entries.where((e) => e.id != entry.id).toList();
      notifyListeners();
      return false;
    }
  }

  /// Ghi một bữa đã nấu (spec 012, US1): calo và tiền tính theo số suất.
  Future<bool> logCooked(Recipe recipe, int servings, {int rescued = 0}) {
    final totals = mealTotals(recipe, servings);
    return _add(LogEntry(
      id: _newId(),
      kind: LogKind.cooked,
      title: recipe.title.trim().isEmpty ? '—' : recipe.title.trim(),
      day: today,
      recipeId: recipe.id,
      servings: servings.clamp(1, 100),
      kcal: totals.kcal,
      cost: totals.cost,
      rescued: rescued.clamp(0, 300),
    ));
  }

  /// Ghi một món bỏ phí vì hết hạn (spec 012, US3).
  Future<bool> logWaste(PantryItem item, double? cost) => _add(LogEntry(
        id: _newId(),
        kind: LogKind.wasted,
        title: item.name.trim().isEmpty ? '—' : item.name.trim(),
        day: today,
        quantity: item.ingredient.quantity,
        unit: item.ingredient.unit,
        cost: cost,
      ));

  Future<bool> delete(String id) async {
    final before = _entries;
    _entries = _entries.where((e) => e.id != id).toList();
    notifyListeners();
    try {
      await _repository.delete(id);
      return true;
    } catch (_) {
      _entries = before;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
