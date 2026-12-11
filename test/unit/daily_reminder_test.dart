import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';
import 'package:btl_ltdd/features/planner/models/week_plan.dart';
import 'package:btl_ltdd/features/recipes/models/ingredient.dart';
import 'package:btl_ltdd/features/recipes/models/recipe.dart';
import 'package:btl_ltdd/features/recipes/models/recipe_step.dart';
import 'package:btl_ltdd/features/reminders/domain/daily_reminder.dart';
import 'package:btl_ltdd/features/reminders/view/reminder_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/reminder_fakes.dart';

PantryItem item(String name, {DateTime? exp, double? q, String? unit}) =>
    PantryItem(ingredient: Ingredient(id: name, name: name, quantity: q, unit: unit), expiresOn: exp);

Recipe recipe(String id, String title, List<String> ingredients) => Recipe(
      id: id,
      ownerId: 'u',
      title: title,
      baseServings: 2,
      ingredients: [for (final n in ingredients) Ingredient(id: n, name: n, quantity: 1, unit: null)],
      steps: const [RecipeStep(id: 's', order: 1, text: 'Nấu')],
    );

MealEntry meal(MealSlot slot, String recipeId, String title, {int day = 3}) =>
    MealEntry(id: '$slot$recipeId', day: day, slot: slot, recipeId: recipeId, title: title, servings: 2);

void main() {
  // Thứ 5, 10/12/2026 (tuần bắt đầu thứ 2, 7/12).
  final day = DateTime(2026, 12, 10, 17);
  final weekStart = DateTime(2026, 12, 7);
  final book = [
    recipe('tc', 'Trứng chiên hành', ['trứng', 'hành lá', 'nước mắm']),
    recipe('tk', 'Thịt kho trứng', ['thịt ba chỉ', 'trứng', 'nước dừa']),
  ];
  final vi = fileTranslator('vi');
  final en = fileTranslator('en');

  group('giờ nhắc', () {
    test('bữa còn lại theo giờ nhắc', () {
      expect(relevantSlots(7 * 60), MealSlot.values);
      expect(relevantSlots(11 * 60 + 30), [MealSlot.lunch, MealSlot.dinner]);
      expect(relevantSlots(17 * 60), [MealSlot.dinner]);
    });

    test('chưa qua giờ nhắc thì bắt đầu từ hôm nay, đã qua thì từ ngày mai; qua tháng mới đúng ngày', () {
      expect(reminderTimes(DateTime(2026, 12, 10, 9), 17 * 60), [
        DateTime(2026, 12, 10, 17),
        DateTime(2026, 12, 11, 17),
        DateTime(2026, 12, 12, 17),
      ]);
      expect(reminderTimes(DateTime(2026, 12, 10, 17), 17 * 60).first, DateTime(2026, 12, 11, 17));
      expect(reminderTimes(DateTime(2026, 12, 31, 20), 7 * 60 + 5), [
        DateTime(2027, 1, 1, 7, 5),
        DateTime(2027, 1, 2, 7, 5),
        DateTime(2027, 1, 3, 7, 5),
      ]);
    });

    test('món trên thực đơn của một ngày; ngày ngoài tuần thì rỗng', () {
      final week = WeekPlan(weekStart: weekStart, entries: [meal(MealSlot.dinner, 'tk', 'Thịt kho trứng'), meal(MealSlot.lunch, 'tc', 'Trứng chiên hành', day: 4)]);
      expect(mealsOn(week, day).map((m) => m.recipeId), ['tk']);
      expect(mealsOn(week, DateTime(2026, 12, 14, 17)), isEmpty);
    });
  });

  group('soạn lời nhắc', () {
    test('không có đồ sắp hết hạn, không có món trên thực đơn → không nhắc', () {
      expect(composeReminder(day: day, minutes: 17 * 60, pantry: const [], meals: const [], recipes: book), isNull);
      final fresh = [item('trứng', exp: DateTime(2026, 12, 20)), item('hành lá')];
      expect(composeReminder(day: day, minutes: 17 * 60, pantry: fresh, meals: const [], recipes: book), isNull);
    });

    test('trứng hết hạn ngày mai, chưa lên món → gợi ý món dùng trứng', () {
      final pantry = [item('trứng', exp: DateTime(2026, 12, 11)), item('hành lá')];
      final r = composeReminder(day: day, minutes: 17 * 60, pantry: pantry, meals: const [], recipes: book)!;
      expect(r.expiring, ['trứng']);
      expect(r.planned, isNull);
      expect(r.suggestion, 'Trứng chiên hành');
      final t = reminderText(r, translate: vi);
      expect(t.title, 'Trứng sắp hết hạn');
      expect(t.body, 'Thử nấu Trứng chiên hành để dùng kịp đồ sắp hết hạn.');
    });

    test('đã lên Thịt kho trứng tối nay, tủ thiếu nước dừa', () {
      final pantry = [item('thịt ba chỉ'), item('trứng', exp: DateTime(2026, 12, 25))];
      final r = composeReminder(day: day, minutes: 17 * 60, pantry: pantry, meals: [meal(MealSlot.dinner, 'tk', 'Thịt kho trứng')], recipes: book)!;
      expect(r.expiring, isEmpty);
      expect(r.planned!.missing, ['nước dừa']);
      final t = reminderText(r, translate: vi);
      expect(t.title, 'Tối nay nấu Thịt kho trứng');
      expect(t.body, 'Tủ còn thiếu: nước dừa.');
      final e = reminderText(r, translate: en);
      expect(e.title, 'Tonight: Thịt kho trứng');
      expect(e.body, 'Still missing from your fridge: nước dừa.');
    });

    test('có cả hai: tiêu đề là đồ sắp hết hạn, nội dung là món tối nay; đủ đồ thì báo đủ', () {
      final pantry = [
        item('thịt ba chỉ', exp: DateTime(2026, 12, 10)),
        item('trứng', exp: DateTime(2026, 12, 11)),
        item('nước dừa'),
      ];
      final r = composeReminder(day: day, minutes: 17 * 60, pantry: pantry, meals: [meal(MealSlot.dinner, 'tk', 'Thịt kho trứng')], recipes: book)!;
      expect(r.expiring, ['thịt ba chỉ', 'trứng'], reason: 'hết hạn hôm nay đứng trước');
      expect(r.suggestion, isNull);
      final t = reminderText(r, translate: vi);
      expect(t.title, 'Thịt ba chỉ, trứng sắp hết hạn');
      expect(t.body, 'Tối nay nấu Thịt kho trứng. Tủ có đủ đồ rồi.');
    });

    test('hạn dùng tính theo chính ngày nhắc; đồ đã quá hạn không tính; tên trùng chỉ ghi một lần', () {
      final pantry = [
        item('trứng', exp: DateTime(2026, 12, 12)),
        item('Trứng', exp: DateTime(2026, 12, 13)),
        item('sữa', exp: DateTime(2026, 12, 9)),
      ];
      expect(composeReminder(day: day, minutes: 17 * 60, pantry: pantry, meals: const [], recipes: const []), isNull,
          reason: 'hôm nay trứng còn 2 ngày, sữa đã quá hạn');
      final later = composeReminder(day: DateTime(2026, 12, 12, 17), minutes: 17 * 60, pantry: pantry, meals: const [], recipes: const [])!;
      expect(later.expiring, ['trứng']);
      expect(reminderText(later, translate: vi).body, 'Mở tủ lạnh trong app để xem món nấu được.');
    });

    test('nhiều đồ: tối đa 2 tên ở tiêu đề', () {
      final exp = DateTime(2026, 12, 10);
      final pantry = [item('cà chua', exp: exp), item('đậu phụ', exp: exp), item('rau muống', exp: exp), item('sữa', exp: exp)];
      final r = composeReminder(day: day, minutes: 17 * 60, pantry: pantry, meals: const [], recipes: const [])!;
      expect(reminderText(r, translate: vi).title, 'Cà chua, đậu phụ và 2 món khác sắp hết hạn');
      expect(reminderText(r, translate: en).title, 'Cà chua, đậu phụ and 2 more expiring soon');
    });

    test('chỉ xét bữa còn lại: nhắc 17:00 bỏ qua bữa trưa; nhắc 7:00 lấy bữa sáng', () {
      final meals = [meal(MealSlot.lunch, 'tc', 'Trứng chiên hành'), meal(MealSlot.breakfast, 'tk', 'Thịt kho trứng')];
      expect(composeReminder(day: day, minutes: 17 * 60, pantry: const [], meals: meals, recipes: book), isNull);
      final morning = composeReminder(day: day, minutes: 7 * 60, pantry: const [], meals: meals, recipes: book)!;
      expect(morning.planned!.slot, MealSlot.breakfast);
      expect(reminderText(morning, translate: vi).title, 'Sáng nay nấu Thịt kho trứng');
    });

    test('công thức đã xoá khỏi sổ: vẫn nhắc theo tên trên thực đơn', () {
      final r = composeReminder(day: day, minutes: 17 * 60, pantry: const [], meals: [meal(MealSlot.dinner, 'gone', 'Canh chua')], recipes: book)!;
      expect(r.planned!.inBook, isFalse);
      final t = reminderText(r, translate: vi);
      expect(t.title, 'Tối nay nấu Canh chua');
      expect(t.body, 'Mở thực đơn trong app để xem chi tiết.');
    });

    test('thiếu nhiều thứ: ghi tối đa 3 tên', () {
      final big = recipe('b', 'Lẩu', ['bò', 'nấm kim châm', 'cải thảo', 'đậu phụ', 'mì tôm']);
      final r = composeReminder(day: day, minutes: 17 * 60, pantry: const [], meals: [meal(MealSlot.dinner, 'b', 'Lẩu')], recipes: [big])!;
      expect(reminderText(r, translate: vi).body, 'Tủ còn thiếu: bò, nấm kim châm, cải thảo và 2 món khác.');
    });
  });
}
