import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app_theme.dart';
import '../../../../ui/soft.dart';
import '../../../home/view/widgets/recipe_cover.dart';
import '../../../planner/domain/shopping_builder.dart';
import '../../../recipes/domain/quantity_parser.dart';
import '../../../recipes/view/display_helpers.dart';
import '../../../recipes/view/recipe_detail_screen.dart';
import '../../domain/pantry_logic.dart';
import '../../models/pantry_item.dart';
import '../../providers/pantry_provider.dart';

/// "3 quả trứng", "hành lá".
String pantryLabel(PantryItem item, String lang) => [
      formatQuantity(item.ingredient.quantity, languageCode: lang),
      item.ingredient.unit ?? '',
      item.name,
    ].where((s) => s.isNotEmpty).join(' ');

/// Một món trong tủ: ô emoji pastel, tên + số lượng, nhãn hạn dùng, nút xoá (spec 011).
class PantryItemTile extends StatelessWidget {
  const PantryItemTile({super.key, required this.item, required this.today, required this.onTap, required this.onDelete});

  final PantryItem item;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final days = daysLeft(item, today);
    final (String? text, Color? bg, Color? fg) = switch (days) {
      null => (null, null, null),
      < 0 => ('fridge.expired'.tr(), c.rose, c.red),
      <= 2 => ('fridge.days_left'.plural(days), c.peach, c.orange),
      _ => ('fridge.expires_on'.tr(args: ['${item.expiresOn!.day}/${item.expiresOn!.month}']), c.fill, c.secondaryLabel),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        key: Key('pantry_${item.id}'),
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: c.pastels[item.name.hashCode.abs() % c.pastels.length], borderRadius: BorderRadius.circular(15)),
              alignment: Alignment.center,
              child: Text(ingredientEmoji(item.name), style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pantryLabel(item, context.locale.languageCode), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  if (text != null) ...[const SizedBox(height: 4), Pill(text, background: bg, foreground: fg, icon: Icons.schedule_rounded)],
                ],
              ),
            ),
            IconButton(
              key: Key('pantry_delete_${item.id}'),
              tooltip: 'common.delete'.tr(),
              icon: Icon(Icons.delete_outline_rounded, color: c.secondaryLabel),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ gợi ý món từ tủ lạnh: ảnh món, tên, nhãn "Đủ đồ" hoặc "Thiếu: …".
class FridgeSuggestionCard extends StatelessWidget {
  const FridgeSuggestionCard({super.key, required this.match, required this.onTap});

  final RecipeMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final r = match.recipe;
    return SizedBox(
      width: 180,
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RecipeCover(title: r.title, imageUrl: r.imageUrl, borderRadius: 16, iconSize: 32),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: match.ready
                        ? Pill('fridge.ready'.tr(), icon: Icons.check_rounded, background: c.green)
                        : Pill('fridge.missing_n'.plural(match.missing.length), background: c.card, foreground: c.label),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recipeDisplayTitle(r), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(
                    match.ready ? 'fridge.ready_hint'.tr() : 'fridge.missing'.tr(args: [match.missing.join(', ')]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nút "Cho N món đã mua vào tủ" ở danh sách đi chợ (spec 011, US3); ẩn khi không còn món nào để chuyển.
class ToFridgeButton extends StatelessWidget {
  const ToFridgeButton({super.key, required this.weekKey, required this.bought});

  final String weekKey;
  final List<ShoppingItem> bought;

  @override
  Widget build(BuildContext context) {
    final pantry = context.watch<PantryProvider>()..ensureListening();
    final fresh = pantry.notImported(weekKey, bought);
    if (fresh.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: OutlinedButton.icon(
        key: const Key('shopping_to_fridge'),
        icon: const Text('🧊', style: TextStyle(fontSize: 18)),
        label: Text('shopping.to_fridge'.plural(fresh.length)),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final n = await pantry.importFromShopping(weekKey, bought);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(n > 0 ? 'shopping.to_fridge_done'.plural(n) : 'fridge.err_save'.tr())));
        },
      ),
    );
  }
}

/// Dải thẻ gợi ý món từ tủ lạnh, cuộn ngang; bấm để mở công thức.
class FridgeSuggestionStrip extends StatelessWidget {
  const FridgeSuggestionStrip({super.key, required this.matches, this.padding = EdgeInsets.zero});

  final List<RecipeMatch> matches;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: matches.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) => FridgeSuggestionCard(
          key: Key('fridge_suggest_${matches[i].recipe.id}'),
          match: matches[i],
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => RecipeDetailScreen(recipeId: matches[i].recipe.id))),
        ),
      ),
    );
  }
}
