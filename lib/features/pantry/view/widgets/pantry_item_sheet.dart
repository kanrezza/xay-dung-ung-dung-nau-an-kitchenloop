import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../recipes/domain/quantity_parser.dart';
import '../../../recipes/models/ingredient.dart';
import '../../models/pantry_item.dart';

/// Form thêm/sửa một món trong tủ: tên, số lượng, đơn vị, hạn dùng (spec 011).
/// Trả về món đã sửa, hoặc `null` nếu huỷ.
Future<PantryItem?> showPantryItemSheet(BuildContext context, {required PantryItem item, required DateTime today}) {
  return showModalBottomSheet<PantryItem>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PantryItemSheet(item: item, today: today),
  );
}

class _PantryItemSheet extends StatefulWidget {
  const _PantryItemSheet({required this.item, required this.today});

  final PantryItem item;
  final DateTime today;

  @override
  State<_PantryItemSheet> createState() => _PantryItemSheetState();
}

class _PantryItemSheetState extends State<_PantryItemSheet> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _quantity = TextEditingController(text: formatQuantity(widget.item.ingredient.quantity));
  late final _unit = TextEditingController(text: widget.item.ingredient.unit ?? '');
  late DateTime? _expires = widget.item.expiresOn;
  bool _badQuantity = false;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final t = widget.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _expires ?? t.add(const Duration(days: 3)),
      firstDate: DateTime(t.year - 1),
      lastDate: DateTime(t.year + 3),
    );
    if (picked != null) setState(() => _expires = picked);
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final qText = _quantity.text.trim();
    final q = qText.isEmpty ? null : parseQuantity(qText);
    if (qText.isNotEmpty && q == null) {
      setState(() => _badQuantity = true);
      return;
    }
    final unit = _unit.text.trim();
    Navigator.pop(
      context,
      PantryItem(
        ingredient: Ingredient(id: widget.item.id, name: name, quantity: q, unit: unit.isEmpty ? null : unit),
        expiresOn: _expires,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('fridge.edit_title'.tr(), style: theme.textTheme.titleLarge),
          const SizedBox(height: 14),
          TextField(key: const Key('pantry_name'), controller: _name, decoration: InputDecoration(labelText: 'fridge.f_name'.tr())),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('pantry_quantity'),
                controller: _quantity,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'fridge.f_quantity'.tr(), errorText: _badQuantity ? 'fridge.err_quantity'.tr() : null),
                onChanged: (_) => setState(() => _badQuantity = false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: TextField(key: const Key('pantry_unit'), controller: _unit, decoration: InputDecoration(labelText: 'fridge.f_unit'.tr()))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('pantry_expiry'),
                onPressed: _pickDate,
                icon: const Icon(Icons.event_rounded, size: 20),
                label: Text(_expires == null ? 'fridge.f_expiry'.tr() : 'fridge.expires_on'.tr(args: ['${_expires!.day}/${_expires!.month}/${_expires!.year}'])),
              ),
            ),
            if (_expires != null)
              IconButton(tooltip: 'fridge.clear_expiry'.tr(), icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _expires = null)),
          ]),
          const SizedBox(height: 16),
          FilledButton(key: const Key('pantry_save'), onPressed: _save, child: Text('common.save'.tr())),
        ],
      ),
    );
  }
}
