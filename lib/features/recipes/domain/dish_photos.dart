import 'text_normalizer.dart';

/// Ảnh món có sẵn trong app (assets/images/dishes, nguồn: Wikimedia Commons — xem CREDITS.md).
/// Công thức chưa có ảnh mà tên khớp một món dưới đây thì dùng ảnh này làm ảnh bìa.
const _photos = <String, String>{
  'pho bo': 'pho_bo', 'pho': 'pho_bo',
  'bun cha': 'bun_cha',
  'goi cuon': 'goi_cuon',
  'thit kho trung': 'thit_kho_trung', 'thit kho': 'thit_kho_trung',
  'ga ran': 'ga_ran', 'ga chien': 'ga_ran',
  'canh chua': 'canh_chua',
  'trung chien': 'trung_chien', 'trung rán': 'trung_chien',
  'salad uc ga': 'salad_uc_ga', 'salad ga': 'salad_uc_ga',
  'com rang': 'com_rang', 'com chien': 'com_rang',
  'canh bi do': 'canh_bi_do', 'sup bi do': 'canh_bi_do',
  'dau phu sot ca chua': 'dau_phu_ca_chua', 'dau sot ca chua': 'dau_phu_ca_chua',
  'rau muong xao': 'rau_muong', 'rau muong': 'rau_muong',
  'ca kho to': 'ca_kho_to', 'ca kho': 'ca_kho_to',
  'mi xao bo': 'mi_xao_bo', 'mi xao': 'mi_xao_bo',
  'chao ga': 'chao_ga',
  'banh mi trung': 'banh_mi_trung', 'banh mi op la': 'banh_mi_trung',
  'sinh to bo': 'sinh_to_bo',
  'che dau xanh': 'che_dau_xanh',
};

/// Tiền tố để lưu/đọc ảnh có sẵn trong app như một đường dẫn ảnh bình thường.
const assetImagePrefix = 'asset:';

/// Đường dẫn asset của ảnh món theo tên công thức (khớp cụm từ dài nhất); `null` nếu không có.
String? dishPhotoFor(String title) {
  final text = ' ${normalizeForSearch(title)} ';
  String? best;
  var bestLen = 0;
  _photos.forEach((phrase, file) {
    final key = normalizeForSearch(phrase);
    if (key.length > bestLen && text.contains(' $key ')) {
      best = file;
      bestLen = key.length;
    }
  });
  return best == null ? null : 'assets/images/dishes/$best.jpg';
}
