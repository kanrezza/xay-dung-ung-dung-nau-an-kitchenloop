import 'package:btl_ltdd/features/pantry/domain/pantry_logic.dart';
import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';
import 'package:btl_ltdd/features/recipes/models/ingredient.dart';
import 'package:btl_ltdd/features/recipes/models/recipe.dart';
import 'package:btl_ltdd/features/recipes/models/recipe_step.dart';
import 'package:flutter_test/flutter_test.dart';

PantryItem item(String name, {double? q, String? unit, DateTime? exp, String? id}) =>
    PantryItem(ingredient: Ingredient(id: id ?? name, name: name, quantity: q, unit: unit), expiresOn: exp);

Recipe recipe(String id, List<String> ingredients) => Recipe(
      id: id,
      ownerId: 'u',
      title: 'Món $id',
      baseServings: 2,
      ingredients: [for (final (i, n) in ingredients.indexed) Ingredient(id: '$i', name: n)],
      steps: const [RecipeStep(id: 's', order: 1, text: 'Nấu')],
    );

void main() {
  final today = DateTime(2026, 12, 10);

  group('so khớp tên', () {
    test('không phân biệt dấu/hoa thường; tên ngắn nằm trong tên dài theo từ', () {
      expect(namesMatch('Trứng', 'trung'), isTrue);
      expect(namesMatch('ba chỉ', 'Thịt ba chỉ'), isTrue);
      expect(namesMatch('trứng', 'trứng vịt'), isTrue);
    });

    test('tên quá ngắn chỉ được trùng hẳn: "cá" không khớp "cà chua", "gà" không khớp "gạo"', () {
      expect(namesMatch('cá', 'cà chua'), isFalse);
      expect(namesMatch('gà', 'gạo tẻ'), isFalse);
      expect(namesMatch('cá', 'Cá'), isTrue);
    });

    test('gia vị cơ bản không tính là thiếu', () {
      for (final s in ['Muối', 'tiêu xay', 'nước mắm', 'Dầu ăn', 'hạt nêm', 'nước']) {
        expect(isStaple(s), isTrue, reason: s);
      }
      expect(isStaple('nước dừa'), isFalse);
      expect(isStaple('thịt'), isFalse);
    });
  });

  group('hạn dùng', () {
    test('số ngày còn lại, sắp hết hạn, đã hết hạn', () {
      expect(daysLeft(item('a', exp: DateTime(2026, 12, 12)), today), 2);
      expect(expiringSoon(item('a', exp: DateTime(2026, 12, 12)), today), isTrue);
      expect(expiringSoon(item('a', exp: DateTime(2026, 12, 13)), today), isFalse);
      expect(isExpired(item('a', exp: DateTime(2026, 12, 9)), today), isTrue);
      expect(daysLeft(item('a'), today), isNull);
    });

    test('xếp: hết hạn trước, rồi sắp hết hạn, rồi theo tên', () {
      final sorted = sortPantry([
        item('tỏi'),
        item('sữa', exp: DateTime(2026, 12, 11)),
        item('bơ', exp: DateTime(2026, 12, 8)),
        item('bắp cải'),
      ], today);
      expect(sorted.map((i) => i.name), ['bơ', 'sữa', 'bắp cải', 'tỏi']);
    });
  });

  group('gộp món', () {
    test('trùng tên và đơn vị: cộng số lượng, giữ hạn sớm hơn', () {
      final a = addToPantry([item('trứng', q: 3, unit: 'quả', exp: DateTime(2026, 12, 20))],
          item('Trứng', q: 2, unit: 'quả', exp: DateTime(2026, 12, 15), id: 'x'));
      expect(a, hasLength(1));
      expect(a.single.ingredient.quantity, 5);
      expect(a.single.expiresOn, DateTime(2026, 12, 15));
    });

    test('khác đơn vị thì thành dòng mới', () {
      final a = addToPantry([item('thịt', q: 500, unit: 'g')], item('thịt', q: 1, unit: 'kg', id: 'y'));
      expect(a, hasLength(2));
    });

    test('gõ nhanh "3 quả trứng" thành món có cấu trúc', () {
      final p = parseQuickItem('3 quả trứng', id: 'n')!;
      expect((p.name, p.ingredient.quantity, p.ingredient.unit), ('trứng', 3.0, 'quả'));
      expect(parseQuickItem('   ', id: 'n'), isNull);
      expect(parseQuickItem('hành lá', id: 'n')!.ingredient.quantity, isNull);
    });
  });

  group('gợi ý món', () {
    final recipes = [
      recipe('trung_chien', ['trứng', 'hành lá', 'nước mắm']),
      recipe('thit_kho', ['thịt ba chỉ', 'trứng', 'nước dừa', 'tỏi']),
      recipe('canh_chua', ['cá lóc', 'me', 'cà chua', 'dứa', 'giá']),
      recipe('com_trang', ['muối']),
    ];

    test('đủ đồ trước, thiếu ≤ 2 thứ sau; thiếu nhiều hoặc không dùng gì trong tủ thì bỏ', () {
      final pantry = [item('trứng'), item('hành lá'), item('ba chỉ')];
      final s = suggestFromPantry(recipes, pantry, today);
      expect(s.map((m) => m.recipe.id), ['trung_chien', 'thit_kho']);
      expect(s.first.ready, isTrue);
      expect(s[1].missing, ['nước dừa', 'tỏi']);
    });

    test('món dùng đồ sắp hết hạn lên trước khi cùng số món thiếu', () {
      final pantry = [item('trứng'), item('thịt ba chỉ', exp: DateTime(2026, 12, 11)), item('nước dừa'), item('tỏi')];
      final s = suggestFromPantry(recipes, pantry, today);
      expect(s.first.recipe.id, 'thit_kho');
      expect(s.first.usesExpiring, 1);
    });

    test('đồ đã hết hạn không được tính', () {
      final s = suggestFromPantry(recipes, [item('trứng', exp: DateTime(2026, 12, 1))], today);
      expect(s, isEmpty);
    });

    test('tủ trống: không gợi ý', () {
      expect(suggestFromPantry(recipes, const [], today), isEmpty);
    });
  });

  group('model', () {
    test('toMap/fromMap giữ nguyên dữ liệu, hạn dùng dạng yyyy-mm-dd', () {
      final s = PantryState(items: [item('trứng', q: 3, unit: 'quả', exp: DateTime(2026, 12, 12))], imported: {'2026-12-07|trung'});
      final map = s.toMap(ownerId: 'u');
      expect((map['items'] as List).single['expiresOn'], '2026-12-12');
      expect((map['items'] as List).single.containsKey('isPlaceholder'), isFalse);
      final back = PantryState.fromMap(map);
      expect(back.items.single.name, 'trứng');
      expect(back.items.single.ingredient.quantity, 3);
      expect(back.items.single.expiresOn, DateTime(2026, 12, 12));
      expect(back.imported, {'2026-12-07|trung'});
      expect(PantryState.fromMap(null).items, isEmpty);
      expect(parseDateKey('12/12/2026'), isNull);
    });
  });
}
