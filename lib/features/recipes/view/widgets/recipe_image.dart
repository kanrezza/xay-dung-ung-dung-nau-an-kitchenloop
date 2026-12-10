import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../domain/dish_photos.dart';

/// Ảnh của công thức/bước nấu, có lưu cache trên đĩa nên xem lại được khi mất
/// mạng. Có vòng quay khi đang tải và biểu tượng thay thế khi tải lỗi (ví dụ
/// offline mà ảnh chưa từng được tải) — không bao giờ ném lỗi ra giao diện.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 0,
    this.fallback,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  /// Hiện khi không có ảnh hoặc tải lỗi. Mặc định: biểu tượng món ăn (không có
  /// ảnh) hoặc ảnh hỏng (tải lỗi).
  final Widget? fallback;

  /// Chiều cao của khung chờ/lỗi khi [height] không được cho.
  static const double _defaultHeight = 100;

  Widget _box(BuildContext context, Widget child) {
    return Container(
      width: width,
      height: height ?? _defaultHeight,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final broken = fallback ?? _box(context, Icon(Icons.broken_image_outlined, size: 40, color: scheme.onSurfaceVariant));
    final Widget content = url.isEmpty
        ? (fallback ?? _box(context, Icon(Icons.restaurant_menu, color: scheme.onSurfaceVariant)))
        // Ảnh có sẵn trong app (ảnh món mẫu) và ảnh người dùng lưu thẳng trong công thức (data URI).
        : url.startsWith(assetImagePrefix) || url.startsWith('assets/')
            ? Image.asset(url.replaceFirst(assetImagePrefix, ''),
                width: width, height: height, fit: fit, errorBuilder: (_, __, ___) => broken)
            : url.startsWith('data:image/')
                ? _InlineImage(url: url, width: width, height: height, fit: fit, fallback: broken)
                : LayoutBuilder(
            // Giải mã ảnh đúng cỡ hiển thị (× mật độ điểm ảnh) thay vì ảnh gốc tới 1600 px:
            // đỡ tốn bộ nhớ và đỡ giật khi cuộn danh sách nhiều ảnh.
            builder: (context, constraints) {
              final dpr = MediaQuery.devicePixelRatioOf(context);
              final w = width ?? (constraints.hasBoundedWidth ? constraints.maxWidth : null);
              return CachedNetworkImage(
                imageUrl: url,
                width: width,
                height: height,
                fit: fit,
                memCacheWidth: w == null || !w.isFinite ? null : (w * dpr).round(),
                placeholder: (context, _) => _box(
                  context,
                  const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                errorWidget: (context, _, __) =>
                    fallback ?? _box(context, Icon(Icons.broken_image_outlined, size: 40, color: scheme.onSurfaceVariant)),
              );
            },
          );
    return ClipRRect(borderRadius: BorderRadius.circular(borderRadius), child: content);
  }
}

/// Ảnh người dùng lưu thẳng trong công thức dạng `data:image/jpeg;base64,...` (không cần Cloud Storage).
/// Giải mã base64 một lần rồi giữ trong bộ nhớ đệm nhỏ để lưới công thức cuộn mượt.
class _InlineImage extends StatelessWidget {
  const _InlineImage({required this.url, required this.fit, required this.fallback, this.width, this.height});

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  static final _cache = <int, Uint8List>{};

  static Uint8List? _decode(String url) {
    final key = Object.hash(url.length, url.hashCode);
    final hit = _cache[key];
    if (hit != null) return hit;
    final i = url.indexOf(';base64,');
    if (i < 0) return null;
    try {
      final bytes = base64Decode(url.substring(i + 8));
      if (_cache.length > 40) _cache.remove(_cache.keys.first);
      return _cache[key] = bytes;
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode(url);
    if (bytes == null) return fallback;
    return Image.memory(bytes, width: width, height: height, fit: fit, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback);
  }
}
