import '../../recipes/domain/legacy_converter.dart';
import '../../recipes/domain/text_normalizer.dart';
import '../../recipes/models/ingredient.dart';
import '../../recipes/models/recipe.dart';
import '../models/pantry_item.dart';

/// Logic thuần của tủ lạnh (spec 011): so khớp tên, gia vị cơ bản, gộp món, gợi ý món, hạn dùng.

/// Khoá so khớp: bỏ dấu, chữ thường, gọn khoảng trắng.
String pantryKey(String name) => normalizeForSearch(name).trim();

/// Gia vị cơ bản: coi như nhà nào cũng có, không tính là "thiếu".
const _staplePrefixes = [
  'muoi', 'tieu', 'duong', 'nuoc mam', 'dau an', 'hat nem', 'bot ngot', 'mi chinh', 'xi dau', 'nuoc tuong', 'dau hao',
  'bot canh', 'giam', 'tuong ot', 'dau o liu', 'nuoc mau',
];
const _stapleExact = ['nuoc', 'nuoc loc', 'nuoc soi', 'da', 'da vien'];

bool isStaple(String name) {
  final k = pantryKey(name);
  if (_stapleExact.contains(k)) return true;
  return _staplePrefixes.any((s) => k == s || k.startsWith('$s '));
}

/// Hai tên cùng chỉ một thứ: trùng hẳn, hoặc tên ngắn nằm trọn trong tên dài theo từng từ
/// ("ba chỉ" ↔ "thịt ba chỉ"). Tên ngắn dưới 3 ký tự chỉ được trùng hẳn, để "cá" không khớp "cà chua".
bool namesMatch(String a, String b) {
  final ka = pantryKey(a), kb = pantryKey(b);
  if (ka.isEmpty || kb.isEmpty) return false;
  if (ka == kb) return true;
  final (short, long) = ka.length <= kb.length ? (ka, kb) : (kb, ka);
  if (short.replaceAll(' ', '').length < 3) return false;
  return ' $long '.contains(' $short ');
}

/// Số ngày còn hạn tính từ [today] (0 = hết hạn hôm nay, âm = đã hết hạn); `null` nếu không ghi hạn.
int? daysLeft(PantryItem item, DateTime today) {
  final e = item.expiresOn;
  if (e == null) return null;
  final t = DateTime(today.year, today.month, today.day);
  return DateTime(e.year, e.month, e.day).difference(t).inHours ~/ 24;
}

/// Sắp hết hạn: còn từ 0 tới [days] ngày.
bool expiringSoon(PantryItem item, DateTime today, {int days = 2}) {
  final d = daysLeft(item, today);
  return d != null && d >= 0 && d <= days;
}

bool isExpired(PantryItem item, DateTime today) {
  final d = daysLeft(item, today);
  return d != null && d < 0;
}

/// Xếp tủ lạnh: đã hết hạn và sắp hết hạn lên đầu, rồi theo tên.
List<PantryItem> sortPantry(List<PantryItem> items, DateTime today) {
  int rank(PantryItem i) => daysLeft(i, today) ?? 1 << 20;
  return [...items]..sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : pantryKey(a.name).compareTo(pantryKey(b.name));
    });
}

String? _unitKey(String? unit) {
  final u = unit?.trim().toLowerCase();
  return u == null || u.isEmpty ? null : u;
}

/// Thêm một món vào tủ: trùng tên (chuẩn hoá) và đơn vị thì cộng số lượng, giữ hạn dùng sớm hơn;
/// không trùng thì thêm dòng mới.
List<PantryItem> addToPantry(List<PantryItem> items, PantryItem add) {
  final key = pantryKey(add.name);
  final unit = _unitKey(add.ingredient.unit);
  final i = items.indexWhere((x) => pantryKey(x.name) == key && _unitKey(x.ingredient.unit) == unit);
  if (i < 0) return [...items, add];
  final old = items[i];
  final q1 = old.ingredient.quantity, q2 = add.ingredient.quantity;
  final quantity = q1 == null && q2 == null ? null : (q1 ?? 0) + (q2 ?? 0);
  final expiry = [old.expiresOn, add.expiresOn].whereType<DateTime>().fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
  return [...items]..[i] = old.copyWith(ingredient: old.ingredient.copyWith(quantity: quantity), expiresOn: expiry);
}

/// Một dòng gõ nhanh ("3 quả trứng") → món trong tủ; `null` nếu không có tên.
PantryItem? parseQuickItem(String line, {required String id, DateTime? expiresOn}) {
  final p = parseLegacyIngredient(line);
  final name = p.name.trim();
  if (name.isEmpty) return null;
  return PantryItem(ingredient: Ingredient(id: id, name: name, quantity: p.quantity, unit: p.unit), expiresOn: expiresOn);
}

/// Kết quả so một công thức với tủ lạnh.
class RecipeMatch {
  const RecipeMatch({required this.recipe, required this.have, required this.missing, required this.usesExpiring});

  final Recipe recipe;

  /// Số nguyên liệu (không tính gia vị cơ bản) đã có trong tủ.
  final int have;

  /// Tên các nguyên liệu còn thiếu.
  final List<String> missing;

  /// Số món sắp hết hạn trong tủ được công thức này dùng.
  final int usesExpiring;

  bool get ready => missing.isEmpty;
}

RecipeMatch matchRecipe(Recipe recipe, List<PantryItem> pantry, DateTime today) {
  var have = 0;
  final missing = <String>[];
  final used = <String>{};
  for (final ing in recipe.ingredients) {
    if (ing.isPlaceholder || isStaple(ing.name)) continue;
    final hit = pantry.where((p) => namesMatch(p.name, ing.name)).toList();
    if (hit.isEmpty) {
      missing.add(ing.name.trim());
    } else {
      have++;
      used.addAll(hit.map((p) => p.id));
    }
  }
  final expiring = pantry.where((p) => used.contains(p.id) && expiringSoon(p, today)).length;
  return RecipeMatch(recipe: recipe, have: have, missing: missing, usesExpiring: expiring);
}

/// Gợi ý món từ tủ lạnh: món dùng ít nhất một thứ trong tủ và thiếu không quá [maxMissing] thứ.
/// Đủ đồ trước, rồi món dùng đồ sắp hết hạn, rồi món dùng nhiều đồ trong tủ hơn.
List<RecipeMatch> suggestFromPantry(List<Recipe> recipes, List<PantryItem> pantry, DateTime today, {int maxMissing = 2}) {
  if (pantry.isEmpty) return const [];
  final usable = pantry.where((p) => !isExpired(p, today)).toList();
  final matches = [
    for (final r in recipes)
      if (matchRecipe(r, usable, today) case final m when m.have > 0 && m.missing.length <= maxMissing) m,
  ];
  matches.sort((a, b) {
    final byMissing = a.missing.length.compareTo(b.missing.length);
    if (byMissing != 0) return byMissing;
    final byExpiring = b.usesExpiring.compareTo(a.usesExpiring);
    if (byExpiring != 0) return byExpiring;
    final byHave = b.have.compareTo(a.have);
    return byHave != 0 ? byHave : a.recipe.title.compareTo(b.recipe.title);
  });
  return matches;
}
