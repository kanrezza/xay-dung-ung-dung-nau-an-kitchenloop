import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../ui/soft.dart';
import '../../planner/domain/week.dart';
import '../../planner/view/widgets/week_header.dart';
import '../data/recap_sharer.dart';
import '../domain/week_summary.dart';
import '../providers/kitchen_log_provider.dart';
import 'stats_format.dart';
import 'widgets/stats_widgets.dart';

/// Màn Thống kê (spec 012, US2–US4): thẻ "Tuần của bạn", ô số liệu, biểu đồ theo ngày, nhật ký bếp.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, this.share});

  /// Gửi ảnh thẻ tuần; mặc định qua bảng chia sẻ của điện thoại (thay được trong test).
  final Future<void> Function(Uint8List png, String text)? share;

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const StatsScreen());

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _recapKey = GlobalKey();
  bool _showCost = false;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KitchenLogProvider>()
        ..ensureListening()
        ..showThisWeek();
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _share(WeekSummary s) async {
    final boundary = _recapKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null || _sharing) return;
    setState(() => _sharing = true);
    try {
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final text = 'stats.share_text'.plural(s.meals);
      await (widget.share ?? shareRecapImage)(bytes.buffer.asUint8List(), text);
    } catch (_) {
      if (mounted) _say('stats.err_share'.tr());
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _editEatOut() async {
    final log = context.read<KitchenLogProvider>();
    final value = await showDialog<double>(context: context, builder: (_) => _EatOutDialog(initial: log.eatOutPrice));
    if (value != null && value > 0) await log.setEatOutPrice(value);
  }

  @override
  Widget build(BuildContext context) {
    final log = context.watch<KitchenLogProvider>();
    final c = AppleColors.of(context);
    final theme = Theme.of(context);
    final lang = context.locale.languageCode;
    final s = log.viewed;
    final saved = s.saved;
    final today = log.isThisWeek ? dayIndexInWeek(log.weekStart, log.today) : -1;
    return Scaffold(
      appBar: AppBar(title: Text('stats.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          WeekHeader(
            weekStart: log.weekStart,
            isThisWeek: log.isThisWeek,
            onPrevious: log.previousWeek,
            onNext: log.nextWeek,
            onThisWeek: log.showThisWeek,
          ),
          const SizedBox(height: 8),
          if (s.isEmpty && !log.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 12),
              child: Column(children: [
                const Text('📊', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 10),
                Text('stats.empty'.tr(), key: const Key('stats_empty'), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              ]),
            )
          else ...[
            RepaintBoundary(
              key: _recapKey,
              child: RecapCard(summary: s, weekStart: log.weekStart, onShare: _sharing ? null : () => _share(s)),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: StatBox(
                    key: const Key('box_kcal'),
                    emoji: '🔥',
                    value: formatKcal(s.kcal, lang),
                    label: 'stats.kcal'.tr(),
                    hint: s.kcalPerServing == null ? null : 'stats.per_serving'.tr(args: [formatKcal(s.kcalPerServing!, lang)]),
                    color: c.peach,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatBox(
                    key: const Key('box_cost'),
                    emoji: '🧾',
                    value: formatMoney(s.cost, lang),
                    label: 'stats.cost'.tr(),
                    hint: s.costPerServing == null ? null : 'stats.per_serving'.tr(args: [formatMoney((s.costPerServing! / 100).round() * 100.0, lang)]),
                    color: c.butter,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: StatBox(
                    key: const Key('box_saved'),
                    emoji: '💰',
                    value: saved == null ? '—' : formatMoney(saved, lang),
                    label: (saved != null && saved < 0 ? 'stats.costlier' : 'stats.saved_label').tr(),
                    hint: 'stats.eat_out_price'.tr(args: [formatMoney(log.eatOutPrice, lang)]),
                    color: c.mint,
                    onTap: _editEatOut,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatBox(
                    key: const Key('box_waste'),
                    emoji: '🗑️',
                    value: formatMoney(s.wasteCost, lang),
                    label: 'stats.waste'.tr(),
                    hint: 'stats.waste_n'.plural(s.wasteCount),
                    color: c.rose,
                  ),
                ),
              ]),
            ),
            if (s.meals > 0 && s.pricedMeals < s.meals)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text('stats.priced_note'.tr(args: ['${s.pricedMeals}', '${s.meals}']),
                    style: theme.textTheme.bodySmall?.copyWith(color: c.secondaryLabel)),
              ),
            Row(children: [
              Expanded(child: SoftSection('stats.by_day'.tr(), padding: const EdgeInsets.fromLTRB(4, 22, 0, 10))),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: CupertinoSlidingSegmentedControl<bool>(
                  groupValue: _showCost,
                  onValueChanged: (v) => setState(() => _showCost = v ?? false),
                  children: {
                    false: Text('stats.kcal_short'.tr(), key: const Key('chart_kcal')),
                    true: Text('stats.cost_short'.tr(), key: const Key('chart_cost')),
                  },
                ),
              ),
            ]),
            SoftCard(child: DayBars(days: s.days, showCost: _showCost, todayIndex: today)),
            SoftSection('stats.journal'.tr(), padding: const EdgeInsets.fromLTRB(4, 22, 0, 10)),
            for (final e in log.viewedEntries)
              LogEntryTile(
                entry: e,
                onDelete: () async {
                  if (!await log.delete(e.id) && mounted) _say('stats.err_save'.tr());
                },
              ),
          ],
        ],
      ),
    );
  }
}

/// Hộp thoại sửa giá một suất ăn ngoài; tự giữ ô nhập để không bị huỷ khi hộp thoại đang đóng.
class _EatOutDialog extends StatefulWidget {
  const _EatOutDialog({required this.initial});

  final double initial;

  @override
  State<_EatOutDialog> createState() => _EatOutDialogState();
}

class _EatOutDialogState extends State<_EatOutDialog> {
  late final _controller = TextEditingController(text: widget.initial.round().toString());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('stats.eat_out_title'.tr()),
      content: TextField(
        key: const Key('eat_out_field'),
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(suffixText: 'đ', helperText: 'stats.eat_out_hint'.tr()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('common.cancel'.tr())),
        FilledButton(
          key: const Key('eat_out_save'),
          onPressed: () => Navigator.pop(context, double.tryParse(_controller.text)),
          child: Text('common.save'.tr()),
        ),
      ],
    );
  }
}
