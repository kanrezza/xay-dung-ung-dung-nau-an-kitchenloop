import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';
import 'package:btl_ltdd/features/recipes/models/ingredient.dart';
import 'package:btl_ltdd/features/recipes/models/recipe.dart';
import 'package:btl_ltdd/features/recipes/models/recipe_step.dart';
import 'package:btl_ltdd/features/stats/domain/cook_logic.dart';
import 'package:flutter_test/flutter_test.dart';

PantryItem item(String name, {double? q, String? unit, double? price, DateTime? exp, String? id}) =>
    PantryItem(ingredient: Ingredient(id: id ?? name, name: name, quantity: q, unit: unit, price: price), expiresOn: exp);

Ingredient ing(String name, double? q, String? unit, {double? price, double? kcal}) =>
    Ingredient(id: name, name: name, quantity: q, unit: unit, price: price, kcal: kcal);

Recipe recipe(List<Ingredient> ingredients, {int servings = 2}) => Recipe(
      id: 'r',
      ownerId: 'u',
      title: 'Món thử',
      baseServings: servings,
      ingredients: ingredients,
      steps: const [RecipeStep(id: 's', order: 1, text: 'Nấu')],
    );

void main() {
  final today = DateTime(2026, 12, 10);

  group('quy đổi đơn vị', () {
    test('cùng đơn vị, g ↔ kg, lạng, ml ↔ l', () {
      expect(convertQuantity(3, 'quả', 'Quả'), 3);
      expect(convertQuantity(0.3, 'kg', 'g'), closeTo(300, 1e-9));
      expect(convertQuantity(200, 'g', 'lạng'), 2);
      expect(convertQuantity(1.5, 'l', 'ml'), 1500);
    });

    test('không ghi đơn vị coi như đếm theo cái; đơn vị khác loại thì không quy đổi', () {
      expect(convertQuantity(4, null, 'quả'), 4);
      expect(convertQuantity(4, 'quả', null), 4);
      expect(convertQuantity(4, null, null), 4);
      expect(convertQuantity(100, null, 'g'), isNull);
      expect(convertQuantity(1, 'bát', 'g'), isNull);
      expect(convertQuantity(1, 'kg', 'ml'), isNull);
    });
  });

  group('trừ tủ khi nấu xong', () {
    test('trừ theo số suất đã chọn; dùng hết thì bỏ khỏi tủ', () {
      final r = recipe([ing('Trứng gà', 2, 'quả'), ing('Thịt ba chỉ', 0.15, 'kg')], servings: 1);
      final pantry = [item('trứng', q: 6, unit: 'quả'), item('ba chỉ', q: 300, unit: 'g')];
      final lines = planDeduction(r, 2, pantry);
      expect(lines.map((l) => (l.item.name, l.need, l.left)), [('trứng', 4.0, 2.0), ('ba chỉ', 300.0, 0.0)]);
      expect(lines.every((l) => l.selectedByDefault), isTrue);
      final after = applyDeduction(pantry, lines);
      expect(after.single.name, 'trứng');
      expect(after.single.ingredient.quantity, 2);
    });

    test('gia vị cơ bản và món không có trong tủ không bị trừ', () {
      final r = recipe([ing('Nước mắm', 2, 'thìa'), ing('Muối', null, null), ing('Hành tây', 1, 'củ')]);
      expect(planDeduction(r, 2, [item('nước mắm', q: 1, unit: 'chai'), item('trứng', q: 3)]), isEmpty);
    });

    test('không rõ lượng: mặc định không chọn; nếu chọn thì bỏ món khỏi tủ', () {
      final r = recipe([ing('Hành lá', 2, 'cây'), ing('Cơm nguội', 2, 'bát')]);
      final pantry = [item('hành lá'), item('cơm', q: 500, unit: 'g')];
      final lines = planDeduction(r, 2, pantry);
      expect(lines.map((l) => l.isUnknown), [true, true]);
      expect(lines.any((l) => l.selectedByDefault), isFalse);
      expect(applyDeduction(pantry, [lines.first]).map((p) => p.name), ['cơm']);
    });

    test('nhiều dòng cùng khớp một món được cộng lại; giá trong tủ giảm theo tỉ lệ', () {
      final r = recipe([ing('trứng', 2, 'quả'), ing('Trứng gà', 1, 'quả')]);
      final pantry = [item('trứng', q: 6, unit: 'quả', price: 24000)];
      final lines = planDeduction(r, 2, pantry);
      expect(lines.single.need, 3);
      final after = applyDeduction(pantry, lines).single;
      expect(after.ingredient.quantity, 3);
      expect(after.ingredient.price, 12000);
    });

    test('đếm món sắp hết hạn được dùng ("cứu khỏi thùng rác")', () {
      final r = recipe([ing('trứng', 2, 'quả'), ing('sữa', 200, 'ml')]);
      final pantry = [
        item('trứng', q: 6, unit: 'quả', exp: DateTime(2026, 12, 11)),
        item('sữa', q: 1, unit: 'l', exp: DateTime(2026, 12, 30)),
      ];
      expect(rescuedCount(planDeduction(r, 2, pantry), today), 1);
    });
  });

  test('calo và tiền của bữa theo số suất; không có số liệu thì null', () {
    final r = recipe([ing('trứng', 2, 'quả', price: 7000, kcal: 140), ing('hành', 1, 'cây', price: 500), ing('muối', null, null)]);
    final t = mealTotals(r, 4);
    expect(t.kcal, 280);
    expect(t.cost, 15000);
    final empty = mealTotals(recipe([ing('trứng', 2, 'quả')]), 2);
    expect((empty.kcal, empty.cost), (null, null));
  });

  group('ước giá đồ bỏ phí', () {
    final recipes = [
      recipe([ing('Sữa tươi', 200, 'ml', price: 6000), ing('Thịt bò', 150, 'g', price: 45000)]),
    ];
    test('dùng giá của chính món nếu có', () {
      expect(estimateItemCost(item('sữa tươi', q: 1, unit: 'l', price: 30000), recipes), 30000);
    });
    test('không có giá thì ước theo công thức, quy đổi đơn vị', () {
      expect(estimateItemCost(item('sữa tươi', q: 1, unit: 'l'), recipes), 30000);
      expect(estimateItemCost(item('thịt bò', q: 0.3, unit: 'kg'), recipes), 90000);
    });
    test('không quy đổi được hoặc không rõ lượng thì null', () {
      expect(estimateItemCost(item('sữa tươi', q: 1, unit: 'hộp'), recipes), isNull);
      expect(estimateItemCost(item('sữa tươi'), recipes), isNull);
      expect(estimateItemCost(item('rau muống', q: 1, unit: 'bó'), recipes), isNull);
    });
  });
}
