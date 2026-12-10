import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Nút tròn nền trắng trên ảnh bìa (spec 010).
class CircleAction extends StatelessWidget {
  const CircleAction({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton.filled(
        style: IconButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.surface, foregroundColor: Theme.of(context).colorScheme.onSurface),
        tooltip: tooltip,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }
}

class CircleBack extends StatelessWidget {
  const CircleBack({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      style: IconButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.surface, foregroundColor: Theme.of(context).colorScheme.onSurface),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      icon: const BackButtonIcon(),
      onPressed: () => Navigator.maybePop(context),
    );
  }
}

/// Nhãn thông tin nhanh (thời gian, số nguyên liệu, thẻ...).
class InfoChip extends StatelessWidget {
  const InfoChip({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.tertiary),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Thanh dính ở đáy màn chi tiết (spec 010): "Nấu cho N người" + nút đen Bắt đầu nấu.
class CookBar extends StatelessWidget {
  const CookBar({super.key, required this.servings, required this.onStart});

  final int servings;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -4))],
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('recipes.cook_for'.tr(), style: theme.textTheme.bodySmall),
                Text('recipes.info_servings'.plural(servings), style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton.icon(
                key: const Key('start_cooking'),
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text('recipes.start_cooking'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
