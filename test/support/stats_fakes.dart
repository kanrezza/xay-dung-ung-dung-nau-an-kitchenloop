import 'dart:async';

import 'package:btl_ltdd/features/planner/domain/week.dart';
import 'package:btl_ltdd/features/stats/data/kitchen_log_repository.dart';
import 'package:btl_ltdd/features/stats/models/log_entry.dart';

/// Nhật ký bếp giả trong bộ nhớ (quyền được test riêng bằng rules trên emulator).
class FakeKitchenLogRepository implements KitchenLogRepository {
  FakeKitchenLogRepository([List<LogEntry>? entries]) : entries = [...?entries];

  final List<LogEntry> entries;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<LogEntry>> watchRange(DateTime from, DateTime to) async* {
    List<LogEntry> pick() => [
          for (final e in entries)
            if (!dateOnly(e.day).isBefore(dateOnly(from)) && !dateOnly(e.day).isAfter(dateOnly(to))) e,
        ];
    yield pick();
    await for (final _ in _changes.stream) {
      yield pick();
    }
  }

  @override
  Future<void> add(LogEntry entry) async {
    entries.add(entry);
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    entries.removeWhere((e) => e.id == id);
    _changes.add(null);
  }
}

/// Cài đặt thống kê trong bộ nhớ.
class MemoryStatsPrefs implements StatsPrefs {
  double? value;

  @override
  Future<double?> loadEatOutPrice() async => value;

  @override
  Future<void> saveEatOutPrice(double price) async => value = price;
}
