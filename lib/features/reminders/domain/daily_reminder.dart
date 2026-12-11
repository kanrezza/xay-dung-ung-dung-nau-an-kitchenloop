import '../../pantry/domain/pantry_logic.dart';
import '../../pantry/models/pantry_item.dart';
import '../../planner/domain/week.dart';
import '../../planner/models/week_plan.dart';
import '../../recipes/models/recipe.dart';

/// Logic thuần của "Nhắc bếp mỗi ngày" (spec 013): chọn ngày giờ nhắc và soạn nội dung một ngày.

/// Giờ nhắc mặc định: 17:00, tính bằng phút trong ngày.
const defaultReminderMinutes = 17 * 60;

/// Số ngày hẹn sẵn, để vài ngày không mở app vẫn được nhắc.
const reminderDaysAhead = 3;

/// Các bữa còn lại trong ngày tính từ giờ nhắc: trước 10:00 xét cả ba bữa, trước 14:00 xét trưa và tối,
/// sau đó chỉ bữa tối.
List<MealSlot> relevantSlots(int minutes) {
  if (minutes < 10 * 60) return MealSlot.values;
  if (minutes < 14 * 60) return const [MealSlot.lunch, MealSlot.dinner];
  return const [MealSlot.dinner];
}

/// Thời điểm nhắc của [count] ngày tới (giờ máy): hôm nay nếu chưa qua giờ nhắc, không thì từ ngày mai.
List<DateTime> reminderTimes(DateTime now, int minutes, {int count = reminderDaysAhead}) {
  DateTime at(int dayOffset) => DateTime(now.year, now.month, now.day + dayOffset, minutes ~/ 60, minutes % 60);
  final start = at(0).isAfter(now) ? 0 : 1;
  return [for (var i = start; i < start + count; i++) at(i)];
}

/// Các món trên thực đơn [week] của ngày [day]; ngày ngoài tuần đó thì rỗng.
List<MealEntry> mealsOn(WeekPlan week, DateTime day) {
  final index = dayIndexInWeek(week.weekStart, day);
  if (index < 0) return const [];
  return week.entries.where((e) => e.day == index).toList();
}

/// Món đã lên thực đơn cho bữa sắp tới của ngày nhắc.
class PlannedMeal {
  const PlannedMeal({required this.slot, required this.title, required this.missing, required this.inBook});

  final MealSlot slot;
  final String title;

  /// Nguyên liệu còn thiếu so với tủ lạnh (không tính gia vị cơ bản).
  final List<String> missing;

  /// Công thức còn trong sổ (đã xoá thì không biết thiếu gì).
  final bool inBook;
}

/// Nội dung nhắc của một ngày, chưa thành chữ (chữ do lớp giao diện ghép theo ngôn ngữ).
class DailyReminder {
  const DailyReminder({required this.day, this.expiring = const [], this.planned, this.suggestion});

  final DateTime day;

  /// Đồ trong tủ hết hạn hôm đó hoặc hôm sau, hết hạn sớm trước.
  final List<String> expiring;

  final PlannedMeal? planned;

  /// Món gợi ý từ tủ lạnh, dùng đồ sắp hết hạn (chỉ khi chưa lên thực đơn).
  final String? suggestion;
}

/// Soạn lời nhắc cho ngày [day]; `null` khi không có gì đáng nhắc (không đồ sắp hết hạn, không món nào
/// trên thực đơn cho bữa còn lại).
DailyReminder? composeReminder({
  required DateTime day,
  required int minutes,
  required List<PantryItem> pantry,
  required List<MealEntry> meals,
  required List<Recipe> recipes,
}) {
  final date = dateOnly(day);

  final soon = [
    for (final item in pantry)
      if (daysLeft(item, date) case final d? when d >= 0 && d <= 1) (item: item, days: d),
  ]..sort((a, b) {
      final byDays = a.days.compareTo(b.days);
      return byDays != 0 ? byDays : pantryKey(a.item.name).compareTo(pantryKey(b.item.name));
    });
  final seen = <String>{};
  final expiring = [
    for (final s in soon)
      if (s.item.name.trim().isNotEmpty && seen.add(pantryKey(s.item.name))) s.item.name.trim(),
  ];

  PlannedMeal? planned;
  for (final slot in relevantSlots(minutes)) {
    final entry = meals.where((m) => m.slot == slot).firstOrNull;
    if (entry == null) continue;
    final recipe = recipes.where((r) => r.id == entry.recipeId).firstOrNull;
    final usable = pantry.where((p) => !isExpired(p, date)).toList();
    planned = PlannedMeal(
      slot: slot,
      title: entry.title.trim().isEmpty ? (recipe?.title ?? '') : entry.title.trim(),
      missing: recipe == null ? const [] : matchRecipe(recipe, usable, date).missing,
      inBook: recipe != null,
    );
    break;
  }

  if (expiring.isEmpty && planned == null) return null;

  String? suggestion;
  if (expiring.isNotEmpty && planned == null) {
    suggestion = suggestFromPantry(recipes, pantry, date).where((m) => m.usesExpiring > 0).firstOrNull?.recipe.title;
  }
  return DailyReminder(day: date, expiring: expiring, planned: planned, suggestion: suggestion);
}

/// Một lời nhắc đã thành chữ, sẵn sàng hẹn giờ.
class ScheduledReminder {
  const ScheduledReminder({required this.at, required this.title, required this.body});

  final DateTime at;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) => other is ScheduledReminder && other.at == at && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(at, title, body);

  @override
  String toString() => 'ScheduledReminder($at, $title, $body)';
}
