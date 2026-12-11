import 'package:easy_localization/easy_localization.dart';

import '../domain/daily_reminder.dart';

/// Dịch một khoá có tham số; mặc định dùng easy_localization (test truyền bản tự đọc file dịch).
typedef Translate = String Function(String key, List<String> args);

String _tr(String key, List<String> args) => key.tr(args: args);

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Ghép tiêu đề và nội dung lời nhắc theo ngôn ngữ đang chọn.
///
/// - Có đồ sắp hết hạn: tiêu đề là tên đồ; nội dung là món đã lên thực đơn, không thì món gợi ý.
/// - Chỉ có món trên thực đơn: tiêu đề là món đó; nội dung là đồ còn thiếu trong tủ.
({String title, String body}) reminderText(DailyReminder r, {Translate translate = _tr}) {
  String names(List<String> list, int max) => list.length <= max
      ? list.join(', ')
      : translate('reminder.names_more', [list.take(max).join(', '), '${list.length - max}']);

  final p = r.planned;
  final plannedLine = p == null ? null : translate('reminder.planned', [translate('reminder.slot_${p.slot.name}', const []), p.title]);
  final fridgeLine = p == null
      ? null
      : p.missing.isNotEmpty
          ? translate('reminder.missing', [names(p.missing, 3)])
          : p.inBook
              ? translate('reminder.all_set', const [])
              : null;

  if (r.expiring.isNotEmpty) {
    final title = _capitalize(translate('reminder.title_expiring', [names(r.expiring, 2)]));
    final String body;
    if (plannedLine != null) {
      body = [_sentence(plannedLine), if (fridgeLine != null) fridgeLine].join(' ');
    } else if (r.suggestion != null) {
      body = translate('reminder.suggest', [r.suggestion!]);
    } else {
      body = translate('reminder.open_fridge', const []);
    }
    return (title: title, body: body);
  }
  return (title: plannedLine ?? '', body: fridgeLine ?? translate('reminder.open_plan', const []));
}

String _sentence(String s) => s.endsWith('.') ? s : '$s.';
