import '../../recipes/models/ingredient.dart';

const Object _unset = Object();

/// Ngày dạng 'yyyy-mm-dd' (lưu hạn dùng, không có giờ).
String dateKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? parseDateKey(Object? raw) {
  if (raw is! String) return null;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
  if (m == null) return null;
  return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

/// Một món trong tủ lạnh (spec 011): nguyên liệu có cấu trúc dùng chung (constitution, nguyên tắc I)
/// kèm hạn dùng tuỳ chọn.
class PantryItem {
  const PantryItem({required this.ingredient, this.expiresOn});

  final Ingredient ingredient;

  /// Ngày hết hạn (chỉ ngày), `null` nếu không ghi.
  final DateTime? expiresOn;

  String get id => ingredient.id;
  String get name => ingredient.name;

  Map<String, dynamic> toMap() => {
        ...ingredient.toMap()..remove('isPlaceholder'),
        'expiresOn': expiresOn == null ? null : dateKey(expiresOn!),
      };

  factory PantryItem.fromMap(Map<String, dynamic> map) =>
      PantryItem(ingredient: Ingredient.fromMap(map), expiresOn: parseDateKey(map['expiresOn']));

  PantryItem copyWith({Ingredient? ingredient, Object? expiresOn = _unset}) => PantryItem(
        ingredient: ingredient ?? this.ingredient,
        expiresOn: identical(expiresOn, _unset) ? this.expiresOn : expiresOn as DateTime?,
      );
}

/// Toàn bộ tủ lạnh của một người: các món và danh sách món đi chợ đã chuyển vào tủ.
class PantryState {
  const PantryState({this.items = const [], this.imported = const {}, this.isSyncing = false});

  final List<PantryItem> items;

  /// Khoá `{tuần}|{khoá món đi chợ}` đã chuyển vào tủ, để không chuyển lần nữa.
  final Set<String> imported;

  /// Còn thay đổi chưa gửi lên máy chủ.
  final bool isSyncing;

  static const maxItems = 300;
  static const maxImported = 1000;

  Map<String, dynamic> toMap({required String ownerId}) => {
        'ownerId': ownerId,
        'items': [for (final i in items) i.toMap()],
        // Giữ phần mới nhất nếu quá giới hạn của rules.
        'imported': imported.length <= maxImported ? imported.toList() : imported.toList().sublist(imported.length - maxImported),
      };

  factory PantryState.fromMap(Map<String, dynamic>? map, {bool isSyncing = false}) {
    if (map == null) return PantryState(isSyncing: isSyncing);
    final raw = map['items'];
    final imported = map['imported'];
    return PantryState(
      items: raw is List ? [for (final m in raw.whereType<Map>()) PantryItem.fromMap(Map<String, dynamic>.from(m))] : const [],
      imported: imported is List ? imported.whereType<String>().toSet() : const {},
      isSyncing: isSyncing,
    );
  }

  PantryState copyWith({List<PantryItem>? items, Set<String>? imported}) =>
      PantryState(items: items ?? this.items, imported: imported ?? this.imported, isSyncing: isSyncing);
}
