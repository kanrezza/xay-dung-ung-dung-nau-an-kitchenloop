import 'package:btl_ltdd/features/stats/domain/week_summary.dart';
import 'package:btl_ltdd/features/stats/models/log_entry.dart';
import 'package:btl_ltdd/features/stats/view/stats_format.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry cooked(String title, DateTime day, {int servings = 2, double? kcal, double? cost, int rescued = 0}) =>
    LogEntry(id: '$title$day', kind: LogKind.cooked, title: title, day: day, servings: servings, kcal: kcal, cost: cost, rescued: rescued);

void main() {
  final week = DateTime(2026, 12, 7); // thứ 2

  test('tổng bữa, suất, calo, tiền, tiết kiệm, món nấu nhiều nhất, theo ngày', () {
    final s = summarizeWeek([
      cooked('Thịt kho', DateTime(2026, 12, 7), servings: 4, kcal: 2000, cost: 80000, rescued: 1),
      cooked('Trứng chiên', DateTime(2026, 12, 8), kcal: 400, cost: 14000),
      cooked('Thịt kho', DateTime(2026, 12, 10), kcal: 1000),
      LogEntry(id: 'w', kind: LogKind.wasted, title: 'sữa', day: DateTime(2026, 12, 9), cost: 9000),
      LogEntry(id: 'w2', kind: LogKind.wasted, title: 'rau', day: DateTime(2026, 12, 9)),
      cooked('Tuần khác', DateTime(2026, 12, 14), cost: 99999),
    ], week, eatOutPrice: 35000);
    expect(s.meals, 3);
    expect(s.servings, 8);
    expect(s.kcal, 3400);
    expect(s.kcalPerServing, 3400 / 8);
    expect(s.cost, 94000);
    expect(s.pricedMeals, 2);
    expect(s.costPerServing, 94000 / 6);
    expect(s.saved, 6 * 35000 - 94000);
    expect((s.wasteCount, s.wasteCost), (2, 9000));
    expect(s.rescued, 1);
    expect((s.topDish, s.topDishCount), ('Thịt kho', 2));
    expect(s.days.map((d) => d.meals), [1, 1, 0, 1, 0, 0, 0]);
    expect(s.days[0].cost, 80000);
    expect(s.isEmpty, isFalse);
  });

  test('tuần trống; chưa có bữa nào có giá thì không tính tiết kiệm', () {
    expect(summarizeWeek([], week, eatOutPrice: 35000).isEmpty, isTrue);
    final s = summarizeWeek([cooked('Canh', DateTime(2026, 12, 9), kcal: 300)], week, eatOutPrice: 35000);
    expect(s.saved, isNull);
    expect(s.costPerServing, isNull);
  });

  test('model: toMap/fromMap giữ nguyên dữ liệu, dữ liệu hỏng trả null', () {
    final e = cooked('Phở bò', DateTime(2026, 12, 9), servings: 3, kcal: 1500.5, cost: 90000, rescued: 2);
    final map = e.toMap(ownerId: 'an');
    expect(map['day'], '2026-12-09');
    expect(map['kind'], 'cooked');
    final back = LogEntry.fromMap('x', map)!;
    expect((back.title, back.day, back.servings, back.kcal, back.cost, back.rescued, back.kind),
        ('Phở bò', DateTime(2026, 12, 9), 3, 1500.5, 90000.0, 2, LogKind.cooked));
    expect(LogEntry.fromMap('y', {'title': 'x', 'day': 'hôm qua'}), isNull);
    expect(LogEntry.fromMap('z', null), isNull);
    final w = LogEntry.fromMap('w', {'kind': 'wasted', 'title': 'sữa', 'day': '2026-12-09', 'quantity': 1, 'unit': 'hộp'})!;
    expect((w.kind, w.quantity, w.unit, w.cost), (LogKind.wasted, 1.0, 'hộp', null));
  });

  test('định dạng số: nhóm hàng nghìn, tiền gọn, calo', () {
    expect(groupDigits(1234567, 'vi'), '1.234.567');
    expect(groupDigits(-9000, 'en'), '-9,000');
    expect(formatMoney(18000, 'vi'), '18.000 đ');
    expect(formatShortMoney(420000, 'vi'), '420k');
    expect(formatShortMoney(1250000, 'vi'), '1,3tr');
    expect(formatShortMoney(1000000, 'en'), '1M');
    expect(formatShortMoney(-20000, 'vi'), '-20k');
    expect(formatShortMoney(500, 'vi'), '500đ');
    expect(formatKcal(12400, 'vi'), '12.400 kcal');
  });
}
