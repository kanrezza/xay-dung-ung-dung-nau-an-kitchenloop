import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app_theme.dart';
import '../../../../ui/soft.dart';
import '../../../recipes/domain/quantity_parser.dart';
import '../../domain/week_summary.dart';
import '../../models/log_entry.dart';
import '../../providers/kitchen_log_provider.dart';
import '../stats_format.dart';
import '../stats_screen.dart';

/// Thẻ "Tuần của bạn" (spec 012, US4): nền tối, số lớn, các điểm nhấn của tuần; chụp thành ảnh để chia sẻ.
class RecapCard extends StatelessWidget {
  const RecapCard({super.key, required this.summary, required this.weekStart, this.onShare});

  final WeekSummary summary;
  final DateTime weekStart;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final lang = context.locale.languageCode;
    final end = weekStart.add(const Duration(days: 6));
    final s = summary;
    final saved = s.saved;
    final chips = <String>[
      if (saved != null && saved >= 0) '💰 ${'stats.recap_saved'.tr(args: [formatShortMoney(saved, lang)])}',
      if (saved != null && saved < 0) '💸 ${'stats.recap_costlier'.tr(args: [formatShortMoney(-saved, lang)])}',
      if (s.rescued > 0) '♻️ ${'stats.recap_rescued'.plural(s.rescued)}',
      if (s.kcal > 0) '🔥 ${formatKcal(s.kcal, lang)}',
      if (s.topDish != null) '🏆 ${'stats.recap_top'.tr(args: [s.topDish!])}',
      if (s.wasteCount > 0) '🗑️ ${'stats.recap_waste'.plural(s.wasteCount)}',
    ];
    const white = Colors.white;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [const Color(0xFF1E1E24), Color.lerp(const Color(0xFF1E1E24), c.orange, 0.35)!],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('stats.recap_title'.tr(), style: const TextStyle(color: white, fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            Text('${weekStart.day}/${weekStart.month} – ${end.day}/${end.month}',
                style: TextStyle(color: white.withValues(alpha: 0.7), fontSize: 13)),
            if (onShare != null)
              IconButton(
                key: const Key('recap_share'),
                tooltip: 'stats.share'.tr(),
                icon: const Icon(Icons.ios_share_rounded, color: white, size: 22),
                onPressed: onShare,
              ),
          ]),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${s.meals}', style: const TextStyle(color: white, fontSize: 56, height: 1, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('stats.recap_meals'.plural(s.meals),
                    style: const TextStyle(color: white, fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in chips)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: white.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(40)),
                child: Text(t, style: const TextStyle(color: white, fontSize: 13.5, fontWeight: FontWeight.w500)),
              ),
          ]),
          const SizedBox(height: 14),
          Text('KitchenLoop', style: TextStyle(color: c.orange, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
        ],
      ),
    );
  }
}

/// Ô số liệu pastel: emoji, giá trị lớn, nhãn, dòng phụ.
class StatBox extends StatelessWidget {
  const StatBox({super.key, required this.emoji, required this.value, required this.label, required this.color, this.hint, this.onTap});

  final String emoji;
  final String value;
  final String label;
  final String? hint;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return SoftCard(
      color: color,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const Spacer(),
            if (onTap != null) Icon(Icons.edit_rounded, size: 16, color: c.secondaryLabel),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.label)),
          ),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.label)),
          if (hint != null) Text(hint!, style: TextStyle(fontSize: 12, color: c.secondaryLabel)),
        ],
      ),
    );
  }
}

/// Biểu đồ 7 cột (thứ 2 → chủ nhật) theo calo hoặc tiền; cột hôm nay màu cam.
class DayBars extends StatelessWidget {
  const DayBars({super.key, required this.days, required this.showCost, this.todayIndex = -1});

  final List<DayTotals> days;
  final bool showCost;
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final lang = context.locale.languageCode;
    final values = [for (final d in days) showCost ? d.cost : d.kcal];
    final max = values.fold<double>(0, (m, v) => v > m ? v : m);
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (values[i] > 0)
                    FittedBox(
                      child: Text(showCost ? formatShortMoney(values[i], lang) : groupDigits(values[i], lang),
                          style: TextStyle(fontSize: 11, color: c.secondaryLabel)),
                    ),
                  const SizedBox(height: 4),
                  Container(
                    key: Key('bar_$i'),
                    height: max <= 0 ? 4 : 4 + 112 * values[i] / max,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: values[i] <= 0 ? c.fill : (i == todayIndex ? c.orange : c.ink),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('stats.d$i'.tr(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.secondaryLabel)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Một dòng nhật ký: bữa đã nấu (🍳) hoặc đồ bỏ phí (🗑️), xoá được.
class LogEntryTile extends StatelessWidget {
  const LogEntryTile({super.key, required this.entry, required this.onDelete});

  final LogEntry entry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final lang = context.locale.languageCode;
    final e = entry;
    final parts = <String>[
      '${'stats.d${e.day.weekday - 1}'.tr()} ${e.day.day}/${e.day.month}',
      if (e.isCooked && e.servings != null) 'stats.servings_n'.plural(e.servings!),
      if (!e.isCooked && e.quantity != null)
        [formatQuantity(e.quantity, languageCode: lang), e.unit ?? ''].where((s) => s.isNotEmpty).join(' '),
      if (e.kcal != null) formatKcal(e.kcal!, lang),
      if (e.cost != null) formatMoney(e.cost!, lang),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        key: Key('log_${e.id}'),
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: e.isCooked ? c.mint : c.rose, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: Text(e.isCooked ? '🍳' : '🗑️', style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.isCooked ? e.title : 'stats.wasted_title'.tr(args: [e.title]),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(parts.join(' · '), style: TextStyle(fontSize: 12.5, color: c.secondaryLabel)),
            ]),
          ),
          IconButton(
            key: Key('log_delete_${e.id}'),
            tooltip: 'common.delete'.tr(),
            icon: Icon(Icons.delete_outline_rounded, color: c.secondaryLabel),
            onPressed: onDelete,
          ),
        ]),
      ),
    );
  }
}

/// Lối tắt ở Trang chủ: hiện khi tuần này đã có bữa hoặc đồ bỏ phí.
class RecapTeaser extends StatelessWidget {
  const RecapTeaser({super.key});

  @override
  Widget build(BuildContext context) {
    final log = context.watch<KitchenLogProvider>()..ensureListening();
    final s = log.current;
    if (s.isEmpty) return const SizedBox.shrink();
    final c = AppleColors.of(context);
    final lang = context.locale.languageCode;
    final saved = s.saved;
    final text = [
      'stats.recap_meals_short'.plural(s.meals),
      if (saved != null && saved > 0) 'stats.recap_saved'.tr(args: [formatShortMoney(saved, lang)]),
      if (s.rescued > 0) 'stats.recap_rescued'.plural(s.rescued),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SoftCard(
        key: const Key('home_recap'),
        color: c.ink,
        onTap: () => Navigator.push(context, StatsScreen.route()),
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(children: [
          const Text('📊', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('stats.recap_title'.tr(), style: TextStyle(color: c.onInk, fontWeight: FontWeight.w700, fontSize: 15)),
              Text(text, style: TextStyle(color: c.onInk.withValues(alpha: 0.75), fontSize: 13)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: c.onInk),
        ]),
      ),
    );
  }
}
