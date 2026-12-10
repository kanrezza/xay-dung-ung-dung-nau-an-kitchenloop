import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../features/recipes/domain/text_normalizer.dart';

/// Thành phần giao diện "hiện đại mềm mại" dùng chung (spec 010): thẻ trắng bo góc lớn, ô pastel có
/// emoji, nút tròn trắng, tiêu đề mục kèm "Xem tất cả", thanh tiến độ chấm – nét đứt.

/// Thẻ trắng bo góc lớn.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap, this.radius = 22});

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppleColors.of(context).card,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Nút tròn nền trắng (quay lại, chia sẻ, thêm…).
class CircleButton extends StatelessWidget {
  const CircleButton({super.key, required this.icon, required this.onPressed, this.tooltip, this.dark = false, this.size = 46, this.badge = false});

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  /// Nút đen (hành động chính), mặc định nút trắng.
  final bool dark;
  final double size;

  /// Chấm cam ở góc (có điều mới).
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final button = Material(
      color: dark ? c.ink : c.card,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.46, color: dark ? c.onInk : c.label),
        ),
      ),
    );
    final child = !badge
        ? button
        : Stack(children: [
            button,
            Positioned(
              right: size * 0.2,
              top: size * 0.2,
              child: Container(width: 9, height: 9, decoration: BoxDecoration(color: c.orange, shape: BoxShape.circle, border: Border.all(color: c.card, width: 1.5))),
            ),
          ]);
    return tooltip == null ? child : Tooltip(message: tooltip!, child: child);
  }
}

/// Tiêu đề mục đậm, liên kết "Xem tất cả ›" màu cam bên phải (tuỳ chọn).
class SoftSection extends StatelessWidget {
  const SoftSection(this.title, {super.key, this.action, this.onAction, this.padding = const EdgeInsets.fromLTRB(20, 26, 12, 10)});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: c.label)),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), visualDensity: VisualDensity.compact),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ]),
            ),
        ],
      ),
    );
  }
}

/// Ô danh mục: emoji lớn trong ô vuông pastel bo góc, nhãn phía dưới.
class PastelTile extends StatelessWidget {
  const PastelTile({super.key, required this.emoji, required this.label, required this.color, this.onTap, this.size = 68});

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: size + 8,
        child: Column(
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.3)),
              alignment: Alignment.center,
              child: Text(emoji, style: TextStyle(fontSize: size * 0.46)),
            ),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppleColors.of(context).label, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

/// Viên nhãn nhỏ: nền tuỳ màu, chữ đậm ("27 phút", "Trưa", "Đang nấu").
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.background, this.foreground, this.icon});

  final String text;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final fg = foreground ?? c.onInk;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background ?? c.ink, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
        Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg)),
      ]),
    );
  }
}

/// Ô thông tin pastel: emoji, nhãn nhỏ, giá trị đậm.
class InfoTile extends StatelessWidget {
  const InfoTile({super.key, required this.emoji, required this.label, required this.value, required this.color});

  final String emoji;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: c.label.withValues(alpha: 0.65))),
          Text(value, maxLines: 2, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.label)),
        ],
      ),
    );
  }
}

/// Thanh tiến độ kiểu theo dõi đơn hàng: các chấm nối bằng nét đứt; chấm đã qua tô cam, chấm hiện tại
/// là vòng tròn có icon, chấm chưa tới là vòng xám.
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.total, required this.current, this.icon = Icons.soup_kitchen_rounded, this.onDark = false});

  final int total;

  /// Chỉ số bước hiện tại (0-based).
  final int current;
  final IconData icon;

  /// Đặt trên nền màu (đầu trang): chấm chưa tới màu trắng mờ.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final n = total.clamp(1, 8);
    final cur = current.clamp(0, n - 1);
    final idle = onDark ? Colors.white.withValues(alpha: 0.7) : c.gray;
    Widget dot(int i) {
      if (i < cur) {
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: c.orange, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
        );
      }
      if (i == cur) {
        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: c.card, shape: BoxShape.circle, border: Border.all(color: c.orange, width: 2)),
          child: Icon(icon, size: 16, color: c.orange),
        );
      }
      return Container(width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: idle, width: 1.5)));
    }

    return Row(
      children: [
        for (var i = 0; i < n; i++) ...[
          dot(i),
          if (i < n - 1) Expanded(child: _Dotted(color: i < cur ? c.orange : idle)),
        ],
      ],
    );
  }
}

class _Dotted extends StatelessWidget {
  const _Dotted({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final count = (box.maxWidth / 6).floor().clamp(1, 60);
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < count; i++) Container(width: 2.5, height: 2.5, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        ],
      );
    });
  }
}

/// Emoji minh hoạ cho một nguyên liệu theo tên (dùng trong danh sách đi chợ, nguyên liệu).
String ingredientEmoji(String name) {
  final t = ' ${normalizeForSearch(name)} ';
  for (final (keys, emoji) in _ingredientEmojis) {
    for (final k in keys) {
      if (t.contains(' $k ')) return emoji;
    }
  }
  return '🛒';
}

/// Thứ tự quan trọng: cụm dài/đặc thù trước ("cà chua" trước "cá", "bơ sáp" trước "bò").
const _ingredientEmojis = <(List<String>, String)>[
  (['ca chua', 'tomato'], '🍅'),
  (['ca rot', 'carrot'], '🥕'),
  (['bo sap', 'qua bo', 'avocado'], '🥑'),
  (['nuoc mam', 'xi dau', 'nuoc tuong', 'dau hao', 'sauce'], '🫙'),
  (['dau an', 'dau o liu', 'oil'], '🫒'),
  (['dau phu', 'tofu'], '🧈'),
  (['dau xanh', 'dau', 'bean'], '🫘'),
  (['banh mi', 'bread'], '🥖'),
  (['banh trang', 'banh pho', 'bun', 'pho', 'mi', 'noodle', 'noodles'], '🍜'),
  (['trung', 'egg', 'eggs'], '🥚'),
  (['thit bo', 'beef'], '🥩'),
  (['thit', 'suon', 'ba chi', 'pork'], '🥓'),
  (['ga', 'chicken'], '🍗'),
  (['tom', 'muc', 'cua', 'shrimp'], '🦐'),
  (['ca', 'fish'], '🐟'),
  (['gao', 'com', 'rice'], '🍚'),
  (['toi', 'garlic'], '🧄'),
  (['hanh', 'onion'], '🧅'),
  (['ot', 'chili'], '🌶️'),
  (['bi do', 'pumpkin'], '🎃'),
  (['dua chuot', 'cucumber'], '🥒'),
  (['rau', 'cai', 'xa lach', 'muong', 'ngo', 'lettuce'], '🥬'),
  (['sua', 'milk'], '🥛'),
  (['duong', 'sugar'], '🍬'),
  (['muoi', 'tieu', 'hat nem', 'salt', 'pepper'], '🧂'),
  (['dua', 'coconut'], '🥥'),
  (['nam', 'mushroom'], '🍄'),
  (['chanh', 'lime', 'lemon'], '🍋'),
  (['gung', 'ginger'], '🫚'),
];
