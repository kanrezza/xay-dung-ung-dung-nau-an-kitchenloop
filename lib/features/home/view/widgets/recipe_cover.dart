import 'package:flutter/material.dart';

import '../../../recipes/domain/dish_photos.dart';
import '../../../recipes/domain/text_normalizer.dart';
import '../../../recipes/view/widgets/recipe_image.dart';

/// Loại món, đoán từ tên để chọn ảnh minh hoạ khi công thức chưa có ảnh.
/// Tông trầm, gần màu nguyên liệu thật (spec 008): [tone] là nền, [ink] là màu icon nét mảnh.
class DishStyle {
  const DishStyle(this.icon, this.tone, this.ink);

  final IconData icon;
  final Color tone;
  final Color ink;
}

const _styles = <String, DishStyle>{
  'soup': DishStyle(Icons.soup_kitchen_outlined, Color(0xFFEAD7CA), Color(0xFF8E5A3F)),
  'noodle': DishStyle(Icons.ramen_dining_outlined, Color(0xFFEFE3C9), Color(0xFF85672F)),
  'egg': DishStyle(Icons.egg_alt_outlined, Color(0xFFF1E8CC), Color(0xFF86743A)),
  'fish': DishStyle(Icons.set_meal_outlined, Color(0xFFD6E0E5), Color(0xFF4B6675)),
  'chicken': DishStyle(Icons.kebab_dining_outlined, Color(0xFFEEDAC6), Color(0xFF8C5E3B)),
  'meat': DishStyle(Icons.outdoor_grill_outlined, Color(0xFFE9D2CC), Color(0xFF884A40)),
  'salad': DishStyle(Icons.eco_outlined, Color(0xFFD8E2D3), Color(0xFF4E6A4A)),
  'rice': DishStyle(Icons.rice_bowl_outlined, Color(0xFFE7E0D4), Color(0xFF6C6153)),
  'dessert': DishStyle(Icons.cake_outlined, Color(0xFFEFD9DC), Color(0xFF8A5060)),
  'pasta': DishStyle(Icons.dinner_dining_outlined, Color(0xFFECDFC2), Color(0xFF80643A)),
  'drink': DishStyle(Icons.local_cafe_outlined, Color(0xFFE3D8CE), Color(0xFF5C4A3D)),
  'default': DishStyle(Icons.restaurant_outlined, Color(0xFFE9E3D9), Color(0xFF6B6155)),
};

/// Từ khoá (đã bỏ dấu) → loại món.
const _keywords = <String, String>{
  'canh': 'soup', 'sup': 'soup', 'lau': 'soup', 'chao': 'soup', 'soup': 'soup',
  'pho': 'noodle', 'bun': 'noodle', 'mi': 'noodle', 'mien': 'noodle', 'hu tieu': 'noodle', 'banh canh': 'noodle', 'ramen': 'noodle', 'noodle': 'noodle',
  'trung': 'egg', 'egg': 'egg', 'omelet': 'egg',
  'ca': 'fish', 'tom': 'fish', 'muc': 'fish', 'cua': 'fish', 'hai san': 'fish', 'oc': 'fish', 'fish': 'fish', 'shrimp': 'fish',
  'ga': 'chicken', 'vit': 'chicken', 'chicken': 'chicken',
  'thit': 'meat', 'bo': 'meat', 'heo': 'meat', 'lon': 'meat', 'suon': 'meat', 'beef': 'meat', 'pork': 'meat', 'steak': 'meat',
  'salad': 'salad', 'rau': 'salad', 'goi': 'salad', 'chay': 'salad', 'nom': 'salad',
  'com': 'rice', 'xoi': 'rice', 'rice': 'rice',
  'banh': 'dessert', 'che': 'dessert', 'kem': 'dessert', 'cake': 'dessert', 'flan': 'dessert',
  'mi y': 'pasta', 'spaghetti': 'pasta', 'pasta': 'pasta', 'nui': 'pasta',
  'tra': 'drink', 'nuoc ep': 'drink', 'sinh to': 'drink', 'ca phe': 'drink', 'smoothie': 'drink',
};

/// Chọn loại món theo từ khoá xuất hiện SỚM NHẤT trong tên ("Thịt kho trứng" → thịt,
/// "Trứng chiên hành" → trứng). Từ khoá dài thắng khi cùng vị trí ("mì ý" hơn "mì").
DishStyle dishStyleFor(String title) {
  final text = ' ${normalizeForSearch(title)} ';
  var best = 'default';
  var bestPos = 1 << 30;
  var bestLen = 0;
  _keywords.forEach((kw, kind) {
    final pos = text.indexOf(' $kw ');
    if (pos < 0) return;
    if (pos < bestPos || (pos == bestPos && kw.length > bestLen)) {
      best = kind;
      bestPos = pos;
      bestLen = kw.length;
    }
  });
  return _styles[best]!;
}

/// Ảnh bìa công thức: ảnh thật nếu có, nếu không thì nền tông trầm + icon nét mảnh theo loại món.
class RecipeCover extends StatelessWidget {
  const RecipeCover({
    super.key,
    required this.title,
    required this.imageUrl,
    this.height,
    this.width,
    this.borderRadius = 0,
    this.iconSize = 48,
  });

  final String title;
  final String imageUrl;
  final double? height;
  final double? width;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final style = dishStyleFor(title);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Chế độ tối: cùng tông nhưng trầm hẳn xuống, icon sáng lên.
    final tone = dark ? Color.lerp(style.tone, Colors.black, 0.72)! : style.tone;
    final ink = dark ? Color.lerp(style.ink, Colors.white, 0.35)! : style.ink;
    final illustration = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        key: const Key('recipe_cover_illustration'),
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(tone, Colors.white, dark ? 0.04 : 0.25)!, tone],
          ),
        ),
        child: Center(child: Icon(style.icon, size: iconSize, color: ink.withValues(alpha: 0.75))),
      ),
    );
    // Chưa có ảnh: dùng ảnh món mẫu có sẵn trong app nếu tên khớp (spec 009).
    final url = imageUrl.isNotEmpty ? imageUrl : (dishPhotoFor(title) ?? '');
    if (url.isEmpty) return illustration;
    return RecipeImage(url: url, width: width, height: height, borderRadius: borderRadius, fallback: illustration);
  }
}
