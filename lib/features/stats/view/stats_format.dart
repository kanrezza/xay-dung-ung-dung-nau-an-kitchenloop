/// Định dạng số cho thống kê (spec 012). Tiếng Việt dùng dấu chấm ngăn hàng nghìn, tiếng Anh dùng dấu phẩy.
String groupDigits(double value, String lang) {
  final n = value.round().abs().toString();
  final sep = lang == 'vi' ? '.' : ',';
  final out = StringBuffer(value.round() < 0 ? '-' : '');
  for (var i = 0; i < n.length; i++) {
    if (i > 0 && (n.length - i) % 3 == 0) out.write(sep);
    out.write(n[i]);
  }
  return out.toString();
}

/// "18.000 đ".
String formatMoney(double value, String lang) => '${groupDigits(value, lang)} đ';

/// Gọn cho thẻ tuần: "420k", "1,2tr" (tiếng Anh "1.2M").
String formatShortMoney(double value, String lang) {
  final v = value.abs();
  final sign = value < 0 ? '-' : '';
  if (v >= 1000000) {
    final m = (v / 100000).round() / 10;
    final text = m == m.roundToDouble() ? m.toInt().toString() : m.toString();
    return lang == 'vi' ? '$sign${text.replaceAll('.', ',')}tr' : '$sign${text}M';
  }
  if (v >= 1000) return '$sign${(v / 1000).round()}k';
  return '$sign${v.round()}đ';
}

/// "12.400 kcal".
String formatKcal(double value, String lang) => '${groupDigits(value, lang)} kcal';
