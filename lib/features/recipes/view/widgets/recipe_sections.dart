import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../app_theme.dart';
import '../../../../ui/soft.dart';
import '../../models/recipe.dart';
import '../display_helpers.dart';
import 'recipe_image.dart';

/// Danh sách nguyên liệu (số lượng + đơn vị + tên).
class IngredientsList extends StatelessWidget {
  const IngredientsList({
    super.key,
    required this.recipe,
    required this.languageCode,
    required this.servings,
  });

  final Recipe recipe;
  final String languageCode;

  /// Số người ăn đang xem; số lượng được quy đổi từ khẩu phần gốc của công thức.
  final int servings;

  @override
  Widget build(BuildContext context) {
    final lines = scaledIngredientLines(recipe, servings, languageCode);
    final names = [for (final i in recipe.ingredients) i.name];
    final c = AppleColors.of(context);
    // Thẻ trắng; mỗi nguyên liệu một dòng có emoji trong ô pastel (spec 010).
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, line) in lines.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(border: Border(top: i == 0 ? BorderSide.none : BorderSide(color: c.separator))),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: c.pastels[i % c.pastels.length], borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: Text(ingredientEmoji(i < names.length ? names[i] : line), style: const TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(line, style: Theme.of(context).textTheme.bodyLarge)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Các bước nấu theo thứ tự, kèm thời gian và ảnh nếu có.
class StepsList extends StatelessWidget {
  const StepsList({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    // Mỗi bước một thẻ trắng, số thứ tự trong vòng tròn cam (spec 010).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final step in recipe.steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: c.peach, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('${step.order}', style: TextStyle(fontWeight: FontWeight.w700, color: c.orange)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(padding: const EdgeInsets.only(top: 4), child: Text(stepDisplayText(step), style: Theme.of(context).textTheme.bodyLarge)),
                        if (step.durationSec != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Pill(formatDuration(step.durationSec!), icon: Icons.timer_outlined, background: c.butter, foreground: c.label),
                          ),
                        if (step.imageUrl != null && step.imageUrl!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: RecipeImage(url: step.imageUrl!, height: 170, width: double.infinity, borderRadius: 16),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Nội dung gốc của công thức cũ, hiển thị nguyên văn để đối chiếu.
class LegacySection extends StatelessWidget {
  const LegacySection({super.key, required this.legacy});

  final RecipeLegacy legacy;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleSmall;
    return Card(
      child: ExpansionTile(
        key: const Key('legacy_section'),
        title: Text('recipes.original_content'.tr()),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        // Mặc định ExpansionTile căn giữa nội dung mở ra; nguyên văn cần căn trái.
        expandedAlignment: Alignment.centerLeft,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        // Bỏ đường kẻ trên/dưới khi mở (đã nằm trong Card).
        shape: const Border(),
        collapsedShape: const Border(),
        children: [
          if (legacy.ingredients.isNotEmpty) ...[
            Text('recipes.legacy_ingredients'.tr(), style: titleStyle),
            const SizedBox(height: 4),
            for (final line in legacy.ingredients) Text('• $line'),
            const SizedBox(height: 12),
          ],
          if (legacy.instructions.trim().isNotEmpty) ...[
            Text('recipes.legacy_instructions'.tr(), style: titleStyle),
            const SizedBox(height: 4),
            Text(legacy.instructions),
          ],
        ],
      ),
    );
  }
}
