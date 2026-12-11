import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../ui/soft.dart';
import '../../recipes/models/ingredient.dart';
import '../../recipes/providers/recipe_list_provider.dart';
import '../../stats/domain/cook_logic.dart';
import '../../stats/providers/kitchen_log_provider.dart';
import '../domain/pantry_logic.dart';
import '../models/pantry_item.dart';
import '../providers/pantry_provider.dart';
import 'widgets/pantry_item_sheet.dart';
import 'widgets/pantry_widgets.dart';

/// Mục Tủ lạnh trong tab Kế hoạch (spec 011): thêm nhanh, món sắp hết hạn, gợi ý món, danh sách đồ.
class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  final _quick = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PantryProvider>().ensureListening();
    });
  }

  @override
  void dispose() {
    _quick.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addQuick() async {
    final text = _quick.text.trim();
    if (text.isEmpty) return;
    final ok = await context.read<PantryProvider>().addQuick(text);
    if (!mounted) return;
    if (ok) {
      _quick.clear();
    } else {
      _say('fridge.err_save'.tr());
    }
  }

  Future<void> _edit(PantryItem item) async {
    final pantry = context.read<PantryProvider>();
    final edited = await showPantryItemSheet(context, item: item, today: pantry.today);
    if (edited == null || !mounted) return;
    if (!await pantry.upsert(edited) && mounted) _say('fridge.err_save'.tr());
  }

  Future<void> _new() {
    final pantry = context.read<PantryProvider>();
    return _edit(PantryItem(ingredient: Ingredient(id: pantry.newId(), name: '')));
  }

  /// Món đã hết hạn: hỏi bỏ đi hay đã dùng hết; bỏ đi thì ghi vào thống kê đồ bỏ phí (spec 012, US3).
  Future<void> _delete(PantryItem item) async {
    final pantry = context.read<PantryProvider>();
    if (isExpired(item, pantry.today)) {
      final toss = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('fridge.waste_title'.tr(args: [item.name])),
          content: Text('fridge.waste_body'.tr()),
          actions: [
            TextButton(key: const Key('waste_used'), onPressed: () => Navigator.pop(ctx, false), child: Text('fridge.waste_used'.tr())),
            FilledButton(key: const Key('waste_toss'), onPressed: () => Navigator.pop(ctx, true), child: Text('fridge.waste_toss'.tr())),
          ],
        ),
      );
      if (toss == null || !mounted) return;
      if (toss) {
        final cost = estimateItemCost(item, context.read<RecipeListProvider>().recipes);
        if (!await context.read<KitchenLogProvider>().logWaste(item, cost) && mounted) _say('fridge.err_save'.tr());
      }
    }
    if (!await pantry.remove(item.id) && mounted) _say('fridge.err_save'.tr());
  }

  @override
  Widget build(BuildContext context) {
    final pantry = context.watch<PantryProvider>();
    final c = AppleColors.of(context);
    final theme = Theme.of(context);
    final items = pantry.items;
    final suggestions = pantry.suggestions(context.watch<RecipeListProvider>().recipes).take(10).toList();
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Thêm nhanh: "3 quả trứng" → món có cấu trúc.
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('fridge_quick'),
                controller: _quick,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addQuick(),
                decoration: InputDecoration(hintText: 'fridge.quick_hint'.tr(), prefixIcon: const Icon(Icons.add_rounded)),
              ),
            ),
            const SizedBox(width: 8),
            CircleButton(key: const Key('fridge_add'), icon: Icons.arrow_upward_rounded, dark: true, tooltip: 'fridge.add'.tr(), onPressed: _addQuick, size: 52),
          ]),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(key: const Key('fridge_form'), onPressed: _new, child: Text('fridge.add_detailed'.tr())),
          ),
          if (pantry.expiringCount > 0)
            SoftCard(
              color: c.rose,
              child: Row(children: [
                const Text('⏰', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(child: Text('fridge.expiring_banner'.plural(pantry.expiringCount), style: theme.textTheme.bodyLarge)),
              ]),
            ),
          if (items.isEmpty && !pantry.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(children: [
                const Text('🧊', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 10),
                Text('fridge.empty'.tr(), key: const Key('fridge_empty'), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              ]),
            )
          else ...[
            SoftSection('fridge.suggest'.tr(), padding: const EdgeInsets.fromLTRB(4, 18, 0, 10)),
            if (suggestions.isEmpty)
              Text('fridge.no_suggest'.tr(), style: theme.textTheme.bodyMedium?.copyWith(color: c.secondaryLabel))
            else
              FridgeSuggestionStrip(matches: suggestions),
            SoftSection('fridge.items'.plural(items.length), padding: const EdgeInsets.fromLTRB(4, 22, 0, 10)),
            for (final item in items)
              PantryItemTile(
                item: item,
                today: pantry.today,
                onTap: () => _edit(item),
                onDelete: () => _delete(item),
              ),
          ],
        ],
      ),
    );
  }
}
