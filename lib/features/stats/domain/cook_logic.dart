import '../../pantry/domain/pantry_logic.dart';
import '../../pantry/models/pantry_item.dart';
import '../../recipes/domain/serving_scaler.dart';
import '../../recipes/models/ingredient.dart';
import '../../recipes/models/recipe.dart';

/// Hệ số quy về gam / mililit.
const _mass = {'g': 1.0, 'gr': 1.0, 'gram': 1.0, 'gam': 1.0, 'kg': 1000.0, 'kilogram': 1000.0, 'ký': 1000.0, 'kí': 1000.0, 'lạng': 100.0};
const _volume = {'ml': 1.0, 'l': 1000.0, 'lít': 1000.0, 'lit': 1000.0, 'liter': 1000.0, 'litre': 1000.0};

String? _unit(String? u) {
  final s = u?.trim().toLowerCase();
  return s == null || s.isEmpty ? null : s;
}

/// Quy đổi [quantity] từ đơn vị [from] sang [to]: cùng đơn vị, g ↔ kg (cả "lạng"), ml ↔ l.
/// Không ghi đơn vị được coi như đếm theo cái ("4 trứng" = "4 quả trứng").
/// `null` nếu không quy đổi được (ví dụ "bát" sang "g").
double? convertQuantity(double quantity, String? from, String? to) {
  final a = _unit(from), b = _unit(to);
  if (a == b) return quantity;
  if (a == null && (b == null || isCountableUnit(b))) return quantity;
  if (b == null && isCountableUnit(a)) return quantity;
  if (_mass.containsKey(a) && _mass.containsKey(b)) return quantity * _mass[a]! / _mass[b]!;
  if (_volume.containsKey(a) && _volume.containsKey(b)) return quantity * _volume[a]! / _volume[b]!;
  return null;
}

double _round2(double v) => (v * 100).round() / 100;

/// Một dòng trong bảng "Nấu xong": món trong tủ sẽ bị trừ bao nhiêu.
class DeductionLine {
  const DeductionLine({required this.item, this.need, this.left});

  /// Món trong tủ (trước khi trừ).
  final PantryItem item;

  /// Lượng món ăn cần, theo đơn vị của món trong tủ; `null` = không tính được.
  final double? need;

  /// Còn lại sau khi trừ; `null` = không tính được (nếu vẫn chọn thì bỏ món khỏi tủ).
  final double? left;

  bool get isUnknown => left == null;
  bool get usesAll => left != null && left! <= 0;

  /// Mặc định chỉ chọn dòng tính được; dòng không rõ lượng để người dùng tự quyết.
  bool get selectedByDefault => !isUnknown;
}

/// Tìm món trong tủ khớp với một nguyên liệu: ưu tiên trùng tên, rồi tên chứa nhau.
PantryItem? _findInPantry(String name, List<PantryItem> pantry) {
  final key = pantryKey(name);
  for (final p in pantry) {
    if (pantryKey(p.name) == key) return p;
  }
  for (final p in pantry) {
    if (namesMatch(p.name, name)) return p;
  }
  return null;
}

/// Lên kế hoạch trừ tủ khi nấu xong [recipe] cho [servings] suất (spec 012, US1).
/// Gia vị cơ bản và dòng giữ chỗ không bị trừ. Nhiều nguyên liệu cùng khớp một món trong tủ
/// (ví dụ trứng ở hai dòng) được cộng lại.
List<DeductionLine> planDeduction(Recipe recipe, int servings, List<PantryItem> pantry) {
  final canScale = recipe.baseServings > 0 && servings > 0;
  final order = <String>[];
  final items = <String, PantryItem>{};
  final needs = <String, double?>{};
  for (final raw in recipe.ingredients) {
    if (raw.isPlaceholder || raw.name.trim().isEmpty || isStaple(raw.name)) continue;
    final item = _findInPantry(raw.name, pantry);
    if (item == null) continue;
    final ing = canScale ? scaleIngredient(raw, recipe.baseServings, servings) : raw;
    final have = item.ingredient.quantity;
    final need = (ing.quantity == null || have == null) ? null : convertQuantity(ing.quantity!, ing.unit, item.ingredient.unit);
    if (!items.containsKey(item.id)) {
      order.add(item.id);
      items[item.id] = item;
      needs[item.id] = need;
    } else {
      final prev = needs[item.id];
      needs[item.id] = (prev == null || need == null) ? null : prev + need;
    }
  }
  return [
    for (final id in order)
      () {
        final item = items[id]!;
        final need = needs[id];
        final have = item.ingredient.quantity;
        if (need == null || have == null) return DeductionLine(item: item);
        final left = _round2(have - need);
        return DeductionLine(item: item, need: _round2(need), left: left < 0.01 ? 0 : left);
      }(),
  ];
}

/// Áp dụng các dòng đã chọn: dùng hết hoặc không rõ lượng thì bỏ món khỏi tủ, còn lại thì giảm số
/// lượng (giá và calo của món giảm theo tỉ lệ).
List<PantryItem> applyDeduction(List<PantryItem> pantry, Iterable<DeductionLine> selected) {
  final byId = {for (final l in selected) l.item.id: l};
  final out = <PantryItem>[];
  for (final p in pantry) {
    final line = byId[p.id];
    if (line == null) {
      out.add(p);
      continue;
    }
    if (line.isUnknown || line.usesAll) continue;
    final have = p.ingredient.quantity!;
    final ratio = have > 0 ? line.left! / have : 0.0;
    double? part(double? v) => v == null ? null : _round2(v * ratio);
    out.add(p.copyWith(
      ingredient: p.ingredient.copyWith(quantity: line.left, price: part(p.ingredient.price), kcal: part(p.ingredient.kcal)),
    ));
  }
  return out;
}

/// Số món sắp hết hạn (còn 0–2 ngày) được dùng trong bữa: "cứu khỏi thùng rác".
int rescuedCount(Iterable<DeductionLine> selected, DateTime today) => selected.where((l) => expiringSoon(l.item, today)).length;

/// Calo và tiền của cả bữa [recipe] nấu cho [servings] suất; `null` nếu không dòng nào có số liệu.
({double? kcal, double? cost}) mealTotals(Recipe recipe, int servings) {
  final canScale = recipe.baseServings > 0 && servings > 0;
  double? kcal, cost;
  for (final raw in recipe.ingredients) {
    if (raw.isPlaceholder) continue;
    final Ingredient ing = canScale ? scaleIngredient(raw, recipe.baseServings, servings) : raw;
    if (ing.kcal != null) kcal = (kcal ?? 0) + ing.kcal!;
    if (ing.price != null) cost = (cost ?? 0) + ing.price!;
  }
  return (kcal: kcal == null ? null : _round2(kcal), cost: cost?.roundToDouble());
}

/// Tiền ước tính của một món trong tủ bị bỏ đi (spec 012, US3): giá của chính món nếu có; không thì
/// ước theo giá trên một đơn vị của cùng nguyên liệu trong công thức của người dùng.
double? estimateItemCost(PantryItem item, List<Recipe> recipes) {
  final own = item.ingredient.price;
  if (own != null) return own;
  final q = item.ingredient.quantity;
  if (q == null) return null;
  final key = pantryKey(item.name);
  double? fromPass(bool exact) {
    for (final r in recipes) {
      for (final ing in r.ingredients) {
        final same = exact ? pantryKey(ing.name) == key : namesMatch(ing.name, item.name);
        if (!same || ing.price == null || ing.quantity == null || ing.quantity! <= 0) continue;
        final converted = convertQuantity(q, item.ingredient.unit, ing.unit);
        if (converted != null) return (ing.price! / ing.quantity! * converted).roundToDouble();
      }
    }
    return null;
  }

  return fromPass(true) ?? fromPass(false);
}
