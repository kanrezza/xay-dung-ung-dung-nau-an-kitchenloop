import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app_theme.dart';
import '../../../../ui/soft.dart';
import '../../../pantry/domain/pantry_logic.dart';
import '../../../pantry/providers/pantry_provider.dart';
import '../../../recipes/domain/quantity_parser.dart';
import '../../../recipes/models/recipe.dart';
import '../../domain/cook_logic.dart';
import '../../providers/kitchen_log_provider.dart';
import '../stats_format.dart';

/// Bảng "Nấu xong" (spec 012, US1): xem trước phần trừ tủ lạnh, lưu bữa vào nhật ký bếp.
/// Trả về `true` khi đã lưu, `false` khi lưu lỗi, `null` khi người dùng bỏ qua.
Future<bool?> showCookDoneSheet(BuildContext context, {required Recipe recipe, required int servings}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => CookDoneSheet(recipe: recipe, servings: servings),
  );
}

class CookDoneSheet extends StatefulWidget {
  const CookDoneSheet({super.key, required this.recipe, required this.servings});

  final Recipe recipe;
  final int servings;

  @override
  State<CookDoneSheet> createState() => _CookDoneSheetState();
}

class _CookDoneSheetState extends State<CookDoneSheet> {
  final _picked = <String, bool>{};
  List<DeductionLine> _lines = const [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    context.read<PantryProvider>().ensureListening();
  }

  bool _isPicked(DeductionLine l) => _picked[l.item.id] ?? l.selectedByDefault;

  Future<void> _save() async {
    setState(() => _saving = true);
    final pantry = context.read<PantryProvider>();
    final log = context.read<KitchenLogProvider>();
    final picked = _lines.where(_isPicked).toList();
    final okPantry = await pantry.applyCooking(picked);
    final okLog = await log.logCooked(widget.recipe, widget.servings, rescued: rescuedCount(picked, pantry.today));
    if (mounted) Navigator.pop(context, okPantry && okLog);
  }

  String _lineText(DeductionLine l, String lang) {
    final unit = l.item.ingredient.unit ?? '';
    String q(double? v) => [formatQuantity(v, languageCode: lang), unit].where((s) => s.isNotEmpty).join(' ');
    if (l.isUnknown) return 'stats.line_unknown'.tr();
    if (l.usesAll) return 'stats.line_all'.tr(args: [q(l.item.ingredient.quantity)]);
    return 'stats.line_left'.tr(args: [q(l.need), q(l.left)]);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final theme = Theme.of(context);
    final lang = context.locale.languageCode;
    final pantry = context.watch<PantryProvider>();
    _lines = planDeduction(widget.recipe, widget.servings, pantry.items);
    final totals = mealTotals(widget.recipe, widget.servings);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          children: [
            const Center(child: Text('🎉', style: TextStyle(fontSize: 44))),
            const SizedBox(height: 6),
            Text('stats.done_title'.tr(), textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
              Pill('stats.servings_n'.plural(widget.servings), background: c.mint, foreground: c.label),
              if (totals.kcal != null) Pill('~${formatKcal(totals.kcal!, lang)}', background: c.peach, foreground: c.label),
              if (totals.cost != null) Pill('~${formatMoney(totals.cost!, lang)}', background: c.butter, foreground: c.label),
            ]),
            SoftSection('stats.deduct_title'.tr(), padding: const EdgeInsets.fromLTRB(4, 20, 0, 6)),
            if (_lines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text('stats.deduct_none'.tr(), style: theme.textTheme.bodyMedium?.copyWith(color: c.secondaryLabel)),
              )
            else
              for (final l in _lines)
                CheckboxListTile(
                  key: Key('deduct_${l.item.id}'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _isPicked(l),
                  onChanged: _saving ? null : (v) => setState(() => _picked[l.item.id] = v ?? false),
                  title: Row(children: [
                    Flexible(child: Text(l.item.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                    if (expiringSoon(l.item, pantry.today)) ...[
                      const SizedBox(width: 8),
                      Pill('stats.expiring'.tr(), background: c.peach, foreground: c.orange),
                    ],
                  ]),
                  subtitle: Text(_lineText(l, lang)),
                ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('cook_done_save'),
              onPressed: _saving ? null : _save,
              child: Text('stats.save_log'.tr()),
            ),
            TextButton(
              key: const Key('cook_done_close'),
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: Text('stats.skip'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}
