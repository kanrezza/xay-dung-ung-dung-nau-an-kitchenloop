import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../../pantry/models/pantry_item.dart' show dateKey, parseDateKey;

/// Loại dòng nhật ký bếp (spec 012).
enum LogKind { cooked, wasted }

/// Một dòng nhật ký bếp: một bữa đã nấu, hoặc một món bỏ phí vì hết hạn.
/// Lưu ở `kitchenLogs/{uid}/entries/{id}`; không sửa sau khi tạo (chỉ xoá).
class LogEntry {
  const LogEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.day,
    this.recipeId,
    this.servings,
    this.quantity,
    this.unit,
    this.kcal,
    this.cost,
    this.rescued = 0,
    this.createdAt,
  });

  final String id;
  final LogKind kind;

  /// Tên món đã nấu, hoặc tên đồ bỏ phí.
  final String title;

  /// Ngày nấu/bỏ (chỉ phần ngày, giờ máy).
  final DateTime day;
  final String? recipeId;

  /// Số suất đã nấu (bữa đã nấu).
  final int? servings;

  /// Số lượng và đơn vị (đồ bỏ phí).
  final double? quantity;
  final String? unit;

  /// Tổng calo và tiền (VND) của cả bữa hoặc của đồ bỏ phí; `null` nếu chưa rõ.
  final double? kcal;
  final double? cost;

  /// Số món sắp hết hạn trong tủ đã được dùng cho bữa này.
  final int rescued;

  /// Thời điểm máy chủ ghi nhận; `null` khi đang chờ đồng bộ.
  final DateTime? createdAt;

  static const int maxTitleLength = 120;

  bool get isCooked => kind == LogKind.cooked;

  Map<String, dynamic> toMap({required String ownerId}) => {
        'ownerId': ownerId,
        'kind': kind.name,
        'title': title.length > maxTitleLength ? title.substring(0, maxTitleLength) : title,
        'day': dateKey(day),
        if (recipeId != null) 'recipeId': recipeId,
        if (servings != null) 'servings': servings,
        if (quantity != null) 'quantity': quantity,
        if (unit != null) 'unit': unit,
        'kcal': kcal,
        'cost': cost,
        'rescued': rescued,
      };

  /// `null` nếu dữ liệu hỏng (thiếu tên hoặc ngày).
  static LogEntry? fromMap(String id, Map<String, dynamic>? map) {
    if (map == null) return null;
    final day = parseDateKey(map['day']);
    final title = map['title'];
    if (day == null || title is! String || title.isEmpty) return null;
    final created = map['createdAt'];
    return LogEntry(
      id: id,
      kind: map['kind'] == 'wasted' ? LogKind.wasted : LogKind.cooked,
      title: title,
      day: day,
      recipeId: map['recipeId'] as String?,
      servings: (map['servings'] as num?)?.toInt(),
      quantity: (map['quantity'] as num?)?.toDouble(),
      unit: map['unit'] as String?,
      kcal: (map['kcal'] as num?)?.toDouble(),
      cost: (map['cost'] as num?)?.toDouble(),
      rescued: (map['rescued'] as num?)?.toInt() ?? 0,
      createdAt: created is Timestamp ? created.toDate() : (created is DateTime ? created : null),
    );
  }
}
