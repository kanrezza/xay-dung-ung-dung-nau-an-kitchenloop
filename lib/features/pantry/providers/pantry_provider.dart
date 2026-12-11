import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../planner/domain/shopping_builder.dart';
import '../../recipes/models/ingredient.dart';
import '../../recipes/models/recipe.dart';
import '../../stats/domain/cook_logic.dart';
import '../data/pantry_repository.dart';
import '../domain/pantry_logic.dart';
import '../models/pantry_item.dart';

/// Trạng thái tủ lạnh (spec 011): danh sách món, thêm/sửa/xoá, nhận đồ từ đi chợ, gợi ý món.
class PantryProvider extends ChangeNotifier {
  PantryProvider({required PantryRepository repository, DateTime Function()? now, String Function()? newId})
      : _repository = repository,
        _now = now ?? DateTime.now,
        _newId = newId ?? (() => const Uuid().v4());

  final PantryRepository _repository;
  final DateTime Function() _now;
  final String Function() _newId;
  StreamSubscription<PantryState>? _sub;
  PantryState _state = const PantryState();
  bool _loading = false;
  bool _loaded = false;

  bool get isLoading => _loading;

  /// Đã nhận dữ liệu tủ lạnh ít nhất một lần (nhắc bếp chờ tới lúc này mới hẹn).
  bool get hasLoaded => _loaded;
  DateTime get today => _now();

  /// Các món, đã hết hạn/sắp hết hạn lên đầu.
  List<PantryItem> get items => sortPantry(_state.items, _now());
  bool get isEmpty => _state.items.isEmpty;
  bool get isSyncing => _state.isSyncing;

  /// Số món sắp hết hạn (≤ 2 ngày) hoặc đã hết hạn.
  int get expiringCount => _state.items.where((i) => expiringSoon(i, _now()) || isExpired(i, _now())).length;

  /// Bắt đầu nghe tủ lạnh (gọi khi màn hình cần, để không tải khi không dùng).
  void ensureListening() {
    if (_sub != null) return;
    _loading = true;
    _sub = _repository.watch().listen((s) {
      _state = s;
      _loading = false;
      _loaded = true;
      notifyListeners();
    }, onError: (Object _) {
      _loading = false;
      notifyListeners();
    });
  }

  Future<bool> _save(PantryState next) async {
    if (next.items.length > PantryState.maxItems) return false;
    _state = next;
    notifyListeners();
    try {
      await _repository.save(next);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Gõ nhanh "3 quả trứng"; trùng tên và đơn vị thì cộng dồn. `false` nếu dòng trống hoặc lưu lỗi.
  Future<bool> addQuick(String line, {DateTime? expiresOn}) {
    final item = parseQuickItem(line, id: _newId(), expiresOn: expiresOn);
    if (item == null) return Future.value(false);
    return _save(_state.copyWith(items: addToPantry(_state.items, item)));
  }

  /// Thêm mới (gộp nếu trùng) hoặc sửa một món theo id.
  Future<bool> upsert(PantryItem item) {
    final i = _state.items.indexWhere((x) => x.id == item.id);
    final items = i < 0 ? addToPantry(_state.items, item) : ([..._state.items]..[i] = item);
    return _save(_state.copyWith(items: items));
  }

  /// Nấu xong (spec 012): trừ các dòng người dùng đã chọn khỏi tủ.
  Future<bool> applyCooking(Iterable<DeductionLine> selected) {
    final lines = selected.toList();
    if (lines.isEmpty) return Future.value(true);
    return _save(_state.copyWith(items: applyDeduction(_state.items, lines)));
  }

  Future<bool> remove(String id) => _save(_state.copyWith(items: _state.items.where((x) => x.id != id).toList()));

  String newId() => _newId();

  /// Khoá nhớ món đi chợ đã chuyển vào tủ.
  static String importKey(String weekKey, ShoppingItem item) => '$weekKey|${item.key}';

  /// Các món đã mua (đã tick) chưa từng chuyển vào tủ.
  List<ShoppingItem> notImported(String weekKey, List<ShoppingItem> bought) =>
      [for (final i in bought) if (!_state.imported.contains(importKey(weekKey, i))) i];

  /// Chuyển đồ đã mua vào tủ (gộp với đồ đang có). Trả về số món đã chuyển.
  Future<int> importFromShopping(String weekKey, List<ShoppingItem> bought) async {
    final fresh = notImported(weekKey, bought);
    if (fresh.isEmpty) return 0;
    var items = _state.items;
    for (final s in fresh) {
      items = addToPantry(items, PantryItem(ingredient: Ingredient(id: _newId(), name: s.name, quantity: s.quantity, unit: s.unit)));
    }
    final ok = await _save(_state.copyWith(items: items, imported: {..._state.imported, for (final s in fresh) importKey(weekKey, s)}));
    return ok ? fresh.length : 0;
  }

  /// Gợi ý món từ tủ lạnh cho danh sách công thức của người dùng.
  List<RecipeMatch> suggestions(List<Recipe> recipes) => suggestFromPantry(recipes, _state.items, _now());

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
