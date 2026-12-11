import '../../planner/domain/week.dart';
import '../models/log_entry.dart';

/// Số liệu một ngày trong biểu đồ tuần.
class DayTotals {
  const DayTotals({this.kcal = 0, this.cost = 0, this.meals = 0});
  final double kcal;
  final double cost;
  final int meals;
}

/// Thống kê một tuần (spec 012, US2–US4), tính từ nhật ký bếp.
class WeekSummary {
  const WeekSummary({
    this.meals = 0,
    this.servings = 0,
    this.kcal = 0,
    this.kcalPerServing,
    this.cost = 0,
    this.costPerServing,
    this.pricedMeals = 0,
    this.saved,
    this.wasteCount = 0,
    this.wasteCost = 0,
    this.rescued = 0,
    this.topDish,
    this.topDishCount = 0,
    this.days = const [],
  });

  final int meals;
  final int servings;
  final double kcal;
  final double? kcalPerServing;

  /// Tiền nguyên liệu của các bữa có giá.
  final double cost;
  final double? costPerServing;

  /// Số bữa có giá (dùng để ghi chú "ước tính từ N bữa").
  final int pricedMeals;

  /// Tiết kiệm so với ăn ngoài; `null` khi chưa có bữa nào có giá. Có thể âm.
  final double? saved;

  final int wasteCount;
  final double wasteCost;
  final int rescued;
  final String? topDish;
  final int topDishCount;

  /// 7 ngày, thứ 2 → chủ nhật.
  final List<DayTotals> days;

  bool get isEmpty => meals == 0 && wasteCount == 0;
}

/// Tổng hợp các dòng nhật ký thuộc tuần bắt đầu [weekStart]. [eatOutPrice] là giá một suất ăn ngoài.
WeekSummary summarizeWeek(Iterable<LogEntry> entries, DateTime weekStart, {required double eatOutPrice}) {
  var meals = 0, servings = 0, pricedMeals = 0, pricedServings = 0, kcalServings = 0, wasteCount = 0, rescued = 0;
  double kcal = 0, cost = 0, saved = 0, wasteCost = 0;
  final dayKcal = List<double>.filled(7, 0), dayCost = List<double>.filled(7, 0), dayMeals = List<int>.filled(7, 0);
  final dishCount = <String, int>{};
  for (final e in entries) {
    final i = dayIndexInWeek(weekStart, e.day);
    if (i < 0) continue;
    if (e.kind == LogKind.wasted) {
      wasteCount++;
      wasteCost += e.cost ?? 0;
      continue;
    }
    final s = (e.servings ?? 1).clamp(1, 100);
    meals++;
    servings += s;
    rescued += e.rescued;
    dayMeals[i]++;
    dishCount[e.title] = (dishCount[e.title] ?? 0) + 1;
    if (e.kcal != null) {
      kcal += e.kcal!;
      kcalServings += s;
      dayKcal[i] += e.kcal!;
    }
    if (e.cost != null) {
      cost += e.cost!;
      pricedMeals++;
      pricedServings += s;
      saved += s * eatOutPrice - e.cost!;
      dayCost[i] += e.cost!;
    }
  }
  String? top;
  var topCount = 0;
  for (final MapEntry(:key, :value) in dishCount.entries) {
    if (value > topCount || (value == topCount && top != null && key.compareTo(top) < 0)) {
      top = key;
      topCount = value;
    }
  }
  return WeekSummary(
    meals: meals,
    servings: servings,
    kcal: kcal,
    kcalPerServing: kcalServings > 0 ? kcal / kcalServings : null,
    cost: cost,
    costPerServing: pricedServings > 0 ? cost / pricedServings : null,
    pricedMeals: pricedMeals,
    saved: pricedMeals > 0 ? saved : null,
    wasteCount: wasteCount,
    wasteCost: wasteCost,
    rescued: rescued,
    topDish: top,
    topDishCount: topCount,
    days: [for (var i = 0; i < 7; i++) DayTotals(kcal: dayKcal[i], cost: dayCost[i], meals: dayMeals[i])],
  );
}
