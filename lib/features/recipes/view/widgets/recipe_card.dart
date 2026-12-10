import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../home/view/widgets/recipe_cover.dart';
import '../../models/recipe.dart';
import '../display_helpers.dart';

enum _CardAction { edit, delete }

/// Một công thức trong lưới: ảnh bìa (ảnh thật hoặc minh hoạ), tên, thời gian, khẩu phần,
/// số nguyên liệu/bước, menu sửa/xoá và nhãn "đang đồng bộ".
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final seconds = recipeTotalSeconds(recipe);
    final title = recipeDisplayTitle(recipe);
    // Thẻ trắng bo góc lớn, ảnh bo tròn bên trong, nhãn thời gian đen (spec 010).
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RecipeCover(title: title, imageUrl: recipe.imageUrl, iconSize: 40),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Material(
                          color: scheme.surface,
                          shape: const CircleBorder(),
                          child: SizedBox(
                            width: 34,
                            height: 34,
                            child: PopupMenuButton<_CardAction>(
                              padding: EdgeInsets.zero,
                              icon: Icon(Icons.more_vert, size: 18, color: scheme.onSurface),
                              onSelected: (action) => action == _CardAction.edit ? onEdit() : onDelete(),
                              itemBuilder: (_) => [
                                PopupMenuItem(value: _CardAction.edit, child: Text('common.edit'.tr())),
                                PopupMenuItem(value: _CardAction.delete, child: Text('common.delete'.tr())),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (seconds > 0)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: _Badge(icon: Icons.schedule, text: formatCookTime(seconds)),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.25)),
                    const SizedBox(height: 3),
                    Text(
                      '${'recipes.n_ingredients'.plural(recipe.ingredients.length)} · '
                      '${'recipes.n_steps'.plural(recipe.steps.length)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (recipe.isSyncing)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          key: Key('syncing_${recipe.id}'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sync, size: 14, color: scheme.tertiary),
                            const SizedBox(width: 4),
                            Text('recipes.syncing'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: scheme.tertiary)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nhãn nhỏ nền tối trên ảnh bìa (thời gian nấu).
class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xE616161A), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
