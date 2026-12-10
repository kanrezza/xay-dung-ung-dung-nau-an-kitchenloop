import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../ui/soft.dart';
import '../../../app_theme.dart';
import '../../community/view/share_flow.dart';
import '../../home/view/widgets/recipe_cover.dart';
import '../../planner/providers/meal_plan_provider.dart';
import '../../planner/view/meal_plan_screen.dart' show showMealPlanError;
import '../../planner/view/widgets/add_meal_sheet.dart';
import '../data/recipe_repository.dart';
import '../models/recipe.dart';
import '../providers/recipe_list_provider.dart';
import 'cooking_mode_screen.dart';
import 'display_helpers.dart';
import 'recipe_editor_screen.dart';
import 'widgets/detail_header.dart';
import 'widgets/recipe_sections.dart';
import 'widgets/recipe_video_section.dart';
import 'widgets/servings_stepper.dart';

/// Xem một công thức: ảnh, tên, ghi chú, nguyên liệu, các bước, nội dung gốc.
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});

  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late final Stream<Recipe?> _stream;
  late final RecipeRepository _repository;

  /// Khẩu phần đang xem; chỉ để quy đổi hiển thị, không bao giờ ghi vào công thức.
  int? _viewServings;
  int? _lastBaseServings;

  @override
  void initState() {
    super.initState();
    _repository = context.read<RecipeRepository>();
    _stream = _repository.watchRecipe(widget.recipeId);
  }

  Future<void> _confirmDelete() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('recipes.delete_title'.tr()),
        content: Text('common.delete_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    navigator.pop(); // thoát trước để không thấy màn hình "không tìm thấy"
    try {
      await _repository.delete(widget.recipeId);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('recipes.err_save_failed'.tr())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Recipe?>(
      stream: _stream,
      builder: (context, snapshot) {
        final recipe = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting && recipe == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        if (recipe == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('recipes.not_found'.tr())),
          );
        }
        return _buildRecipe(context, recipe);
      },
    );
  }

  Future<void> _addToPlan(Recipe recipe) async {
    final plan = context.read<MealPlanProvider>();
    final choice = await showAddMealSheet(
      context,
      weekStart: plan.weekStart,
      recipes: const [],
      recipe: recipe,
    );
    if (choice == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await plan.add(
      day: choice.day,
      slot: choice.slot,
      recipeId: recipe.id,
      title: recipe.title,
      servings: choice.servings,
    );
    if (!mounted) return;
    if (error != null) {
      showMealPlanError(context, error);
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text('recipes.added_to_plan'.tr(args: ['planner.day_${choice.day}'.tr(), slotLabel(choice.slot).toLowerCase()])),
      ));
    }
  }

  Widget _buildRecipe(BuildContext context, Recipe recipe) {
    final lang = context.locale.languageCode;
    // Khẩu phần gốc đổi (ví dụ vừa sửa công thức): quay về xem theo khẩu phần gốc mới.
    if (_lastBaseServings != recipe.baseServings) {
      _lastBaseServings = recipe.baseServings;
      _viewServings = null;
    }
    final servings = _viewServings ?? recipe.baseServings;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final seconds = recipeTotalSeconds(recipe);
    final c = AppleColors.of(context);
    Route<void> editRoute() => RecipeEditorScreen.route(
          context,
          existing: recipe,
          tagSuggestions: context.read<RecipeListProvider>().availableTags.map((t) => t.label).toList(),
        );
    // Bố cục kiểu trang sản phẩm (spec 010): ảnh trong khung bo tròn lớn có nút tròn trắng, thông tin,
    // ô pastel, thanh "Bắt đầu nấu" dính ở đáy.
    return Scaffold(
      // Chừa vùng thanh trạng thái để nội dung cuộn không đè lên giờ/pin.
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: AspectRatio(
                          aspectRatio: 1.05,
                          child: RecipeCover(title: recipeDisplayTitle(recipe), imageUrl: recipe.imageUrl, iconSize: 72)),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: CircleButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Row(children: [
                        CircleButton(
                          key: const Key('edit_recipe'),
                          icon: Icons.edit_outlined,
                          tooltip: 'common.edit'.tr(),
                          onPressed: () => Navigator.push(context, editRoute()),
                        ),
                        const SizedBox(width: 8),
                        CircleButton(
                            key: const Key('delete_recipe'),
                            icon: Icons.delete_outline_rounded,
                            tooltip: 'common.delete'.tr(),
                            onPressed: _confirmDelete),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              sliver: SliverList.list(
                children: [
                  if (recipe.tags.isNotEmpty) ...[
                    Text(recipe.tags.join('  ·  ').toUpperCase(),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1, color: c.indigo)),
                    const SizedBox(height: 6),
                  ],
                  Text(recipeDisplayTitle(recipe), style: textTheme.headlineMedium),
                  if (recipe.isSyncing)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        key: const Key('detail_syncing'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sync, size: 16, color: c.orange),
                          const SizedBox(width: 4),
                          Text('recipes.syncing'.tr(), style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Khẩu phần: nhãn bên trái, nút −/+ bên phải (như chọn số lượng sản phẩm).
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('recipes.f_servings'.tr(), style: textTheme.labelLarge),
                            if (servings != recipe.baseServings)
                              Text('recipes.servings_original'.plural(recipe.baseServings), style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                      ServingsStepper(value: servings, onChanged: (value) => setState(() => _viewServings = value)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Ô thông tin pastel.
                  Row(
                    children: [
                      Expanded(
                          child: InfoTile(
                              emoji: '⏱️',
                              label: 'recipes.meta_time'.tr(),
                              value: seconds > 0 ? formatCookTime(seconds) : '—',
                              color: c.peach)),
                      const SizedBox(width: 8),
                      Expanded(
                          child: InfoTile(
                              emoji: '🧂', label: 'recipes.tile_ingredients'.tr(), value: '${recipe.ingredients.length}', color: c.mint)),
                      const SizedBox(width: 8),
                      Expanded(
                          child:
                              InfoTile(emoji: '📝', label: 'recipes.tile_steps'.tr(), value: '${recipe.steps.length}', color: c.lavender)),
                    ],
                  ),
                  if (recipe.note.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(recipe.note, style: textTheme.bodyLarge?.copyWith(color: c.secondaryLabel)),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('add_to_plan'),
                          onPressed: () => _addToPlan(recipe),
                          icon: const Icon(Icons.event_available_rounded, size: 20),
                          label: Text('recipes.add_to_plan'.tr()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      CircleButton(
                          key: const Key('share_recipe'),
                          icon: Icons.ios_share_rounded,
                          tooltip: 'community.share'.tr(),
                          onPressed: () => shareRecipe(context, recipe),
                          size: 50),
                    ],
                  ),
                  const SizedBox(height: 20),
                  RecipeVideoSection(recipe: recipe),
                  SoftSection('recipes.ingredients'.tr(), padding: const EdgeInsets.fromLTRB(2, 24, 0, 10)),
                  IngredientsList(recipe: recipe, languageCode: lang, servings: servings),
                  SoftSection('recipes.steps'.tr(), padding: const EdgeInsets.fromLTRB(2, 24, 0, 10)),
                  StepsList(recipe: recipe),
                  if (recipe.legacy != null) ...[
                    const SizedBox(height: 20),
                    LegacySection(legacy: recipe.legacy!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      // Thanh dính ở đáy: số người đang nấu + nút Bắt đầu nấu (2 chạm từ danh sách).
      bottomNavigationBar: CookBar(
        servings: servings,
        onStart: () => Navigator.push(context, CookingModeScreen.route(context, recipe, servings: servings)),
      ),
    );
  }
}
