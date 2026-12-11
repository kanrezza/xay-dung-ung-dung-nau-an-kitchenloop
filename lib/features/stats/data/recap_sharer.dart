import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Gửi thẻ "Tuần của bạn" (ảnh PNG) qua bảng chia sẻ của điện thoại (spec 012, US4).
Future<void> shareRecapImage(Uint8List png, String text) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/kitchenloop_tuan_cua_ban.png');
  await file.writeAsBytes(png, flush: true);
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'image/png')], text: text));
}
