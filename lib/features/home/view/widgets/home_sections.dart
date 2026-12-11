import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../app_theme.dart';
import '../../../../ui/soft.dart';
import '../../../stats/view/widgets/stats_widgets.dart';
import '../../../planner/models/week_plan.dart';
import '../../../planner/view/widgets/add_meal_sheet.dart';
import '../../../recipes/domain/text_normalizer.dart';
import '../../../recipes/models/cooking_session.dart';
import '../../../recipes/models/recipe.dart';
import '../../../recipes/view/display_helpers.dart';
import '../shell_destination.dart';
import 'recipe_cover.dart';

/// Các khối của Trang chủ, phong cách "hiện đại mềm mại" (spec 010).

/// Tiêu đề một mục kèm liên kết "Xem tất cả" (giữ tên cũ cho các chỗ gọi).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SoftSection(text, action: action, onAction: onAction);
}

/// Emoji cho một danh mục (thẻ công thức) theo từ khoá.
String categoryEmoji(String tag) {
  final t = ' ${normalizeForSearch(tag)} ';
  const map = <String, String>{
    'nhanh': '⚡', 'chay': '🥗', 'com': '🍚', 'trang mieng': '🍮', 'sang': '🍳', 'sinh vien': '🎒',
    'cuoi tuan': '🎉', 'kieng': '🥑', 'man': '🍖', 'nuoc': '🍜', 'canh': '🍲', 'banh': '🥐', 'do uong': '🥤',
  };
  for (final e in map.entries) {
    if (t.contains(' ${e.key}')) return e.value;
  }
  return '🍽️';
}

/// Thẻ "Đang nấu" ở đầu trang: tên món lớn, tiến độ dạng chấm, nút tiếp tục tròn đen.
class CookingNowCard extends StatelessWidget {
  const CookingNowCard({super.key, required this.recipe, required this.session, required this.onTap});

  final Recipe recipe;
  final CookingSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final total = recipe.steps.length;
    final step = (session.stepIndex + 1).clamp(1, total == 0 ? 1 : total);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text('home.continue'.tr(), style: TextStyle(fontSize: 13, color: c.secondaryLabel)),
              const SizedBox(width: 8),
              Pill('home.cooking_now'.tr(), icon: Icons.local_fire_department_rounded, background: c.ink),
            ]),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(recipeDisplayTitle(recipe),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 26)),
                ),
                CircleButton(icon: Icons.arrow_outward_rounded, onPressed: onTap, dark: true, size: 48),
              ],
            ),
            const SizedBox(height: 12),
            StepDots(total: total, current: step - 1),
            const SizedBox(height: 8),
            Text('recipes.step_of'.tr(args: ['$step', '$total']), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Một món của hôm nay: thẻ trắng có ảnh bo góc, viên nhãn bữa ăn, tên món, số người.
class TodayMealTile extends StatelessWidget {
  const TodayMealTile({super.key, required this.entry, required this.recipe, required this.onTap});

  final MealEntry entry;
  final Recipe? recipe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return SizedBox(
      width: 210,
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
                  RecipeCover(title: entry.title, imageUrl: recipe?.imageUrl ?? '', borderRadius: 16, iconSize: 32),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Pill(slotLabel(entry.slot), icon: slotIcon(entry.slot), background: c.card, foreground: c.label),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('planner.servings_n'.plural(entry.servings), style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ gợi ý: nền pastel bo góc lớn, ảnh món bo góc, viên nhãn thời gian đen, tên món đậm.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({super.key, required this.recipe, required this.onTap, this.tint});

  final Recipe recipe;
  final VoidCallback onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final secs = recipeTotalSeconds(recipe);
    final c = AppleColors.of(context);
    return SizedBox(
      width: 170,
      child: SoftCard(
        onTap: onTap,
        color: tint ?? c.peach,
        radius: 26,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RecipeCover(title: recipe.title, imageUrl: recipe.imageUrl, borderRadius: 18, iconSize: 34),
                  if (secs > 0) Positioned(right: 8, top: 8, child: Pill(formatCookTime(secs))),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(recipeDisplayTitle(recipe),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.label)),
            const SizedBox(height: 2),
            Text('recipes.info_servings'.plural(recipe.baseServings), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}

/// Ô số liệu "Tuần này": nền pastel, emoji, số lớn, nhãn.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.emoji, required this.value, required this.label, required this.color, this.onTap});

  final String emoji;
  final int value;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return SoftCard(
      onTap: onTap,
      color: color,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 10),
          Text('$value', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: c.label)),
          Text(label, maxLines: 2, style: TextStyle(fontSize: 12.5, color: c.label.withValues(alpha: 0.7), height: 1.25)),
        ],
      ),
    );
  }
}

/// Ba ô số liệu "Tuần này": bữa đã xếp, món cần mua, số công thức; bấm để mở tab tương ứng.
class WeekStats extends StatelessWidget {
  const WeekStats({super.key, required this.week, required this.toBuy, required this.recipes, required this.onOpen});

  final int week;
  final int toBuy;
  final int recipes;
  final void Function(ShellDestination destination) onOpen;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: StatTile(
                  key: const Key('stat_week'),
                  emoji: '🍽️',
                  value: week,
                  label: 'home.stat_week'.tr(),
                  color: c.mint,
                  onTap: () => onOpen(ShellDestination.planner)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(
                  key: const Key('stat_shopping'),
                  emoji: '🛒',
                  value: toBuy,
                  label: 'home.stat_shopping'.tr(),
                  color: c.butter,
                  onTap: () => onOpen(ShellDestination.shopping)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(
                  key: const Key('stat_recipes'),
                  emoji: '📖',
                  value: recipes,
                  label: 'home.stat_recipes'.tr(),
                  color: c.sky,
                  onTap: () => onOpen(ShellDestination.recipes)),
            ),
          ],
        ),
        ),
        // Thống kê tuần (spec 012).
        const RecapTeaser(),
      ]),
    );
  }
}
