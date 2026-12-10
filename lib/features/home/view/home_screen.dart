import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../ui/soft.dart';
import '../../account/providers/profile_provider.dart';
import '../../admin/view/widgets/admin_home_card.dart';
import '../../community/view/widgets/announcement_banner.dart';
import '../../pantry/providers/pantry_provider.dart';
import '../../pantry/view/widgets/pantry_widgets.dart';
import '../../planner/domain/shopping_builder.dart';
import '../../planner/providers/meal_plan_provider.dart';
import '../../planner/providers/shopping_provider.dart';
import '../../recipes/data/cooking_session_store.dart';
import '../../recipes/models/cooking_session.dart';
import '../../recipes/models/recipe.dart';
import '../../recipes/providers/recipe_list_provider.dart';
import '../../recipes/view/cooking_mode_screen.dart';
import '../../recipes/view/recipe_detail_screen.dart';
import '../../recipes/view/recipe_editor_screen.dart';
import 'shell_destination.dart';
import 'widgets/home_header.dart';
import 'widgets/home_sections.dart';

/// Trang chủ: lời chào, số liệu nhanh, món hôm nay, nấu tiếp, gợi ý.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpen,
    this.refreshToken = 0,
    this.now,
  });

  /// Mở một tab (hoặc tab con) trong khung chính.
  final void Function(ShellDestination destination) onOpen;

  /// Tăng mỗi khi tab Trang chủ được chọn lại, để đọc lại các món đang nấu dở.
  final int refreshToken;
  final DateTime Function()? now;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<CookingSession>> _sessions;

  /// Đã cuộn khỏi đầu trang: hiện nền sau thanh trạng thái để chữ giờ/pin không đè lên nội dung.
  final _scroll = ScrollController();
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _sessions = context.read<CookingSessionStore>().loadAll();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PantryProvider>().ensureListening();
    });
    _scroll.addListener(() {
      final scrolled = _scroll.hasClients && _scroll.offset > 12;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.refreshToken != widget.refreshToken) {
      _sessions = context.read<CookingSessionStore>().loadAll();
    }
  }

  String _greeting(DateTime now) {
    if (now.hour < 11) return 'home.greeting_morning'.tr();
    if (now.hour < 18) return 'home.greeting_afternoon'.tr();
    return 'home.greeting_evening'.tr();
  }

  void _openDetail(String id) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => RecipeDetailScreen(recipeId: id)));

  Future<void> _continue(Recipe recipe) async {
    await Navigator.push(context, CookingModeScreen.route(context, recipe));
    if (mounted) setState(() => _sessions = context.read<CookingSessionStore>().loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recipeList = context.watch<RecipeListProvider>();
    final plan = context.watch<MealPlanProvider>();
    // Cùng đồng hồ với thực đơn (test truyền vào cố định), để lời chào và "hôm nay" khớp nhau.
    final now = widget.now?.call() ?? plan.now;
    final recipes = {for (final r in recipeList.recipes) r.id: r};
    final today = plan.today;
    final weekCount = plan.thisWeek.entries.length;
    // "Cần mua": các dòng chưa tick của tuần này (trạng thái đi chợ chỉ biết khi đang xem tuần này).
    final shopping = context.watch<ShoppingProvider>();
    final checked = shopping.weekStart == plan.thisWeekStart ? shopping.state.checked : const <String>{};
    final toBuy = buildShoppingList(
            plan: plan.thisWeek, recipes: recipes, extras: shopping.weekStart == plan.thisWeekStart ? shopping.state.extras : const [])
        .items
        .where((i) => !checked.contains(i.key))
        .length;
    final planned = plan.thisWeek.entries.map((e) => e.recipeId).toSet();
    final suggestions = [
      ...recipeList.recipes.where((r) => !planned.contains(r.id)),
      ...recipeList.recipes.where((r) => planned.contains(r.id)),
    ].take(8).toList();

    final c = AppleColors.of(context);
    final profile = context.watch<ProfileProvider>().profile;
    final categories = recipeList.availableTags.take(10).toList();
    final fridge = context.watch<PantryProvider>().suggestions(recipeList.recipes).take(8).toList();

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async => setState(() => _sessions = context.read<CookingSessionStore>().loadAll()),
            child: ListView(
              controller: _scroll,
              padding: EdgeInsets.zero,
              children: [
                // --- Đầu trang chuyển màu cam đào: ảnh đại diện, lời chào, câu hỏi lớn, món đang nấu, tìm kiếm ---
                HomeHeader(
                  greeting: _greeting(now),
                  profile: profile,
                  onOpenAccount: () => widget.onOpen(ShellDestination.account),
                  onAddRecipe: () => Navigator.push(context, RecipeEditorScreen.route(context)),
                  onSearch: () => widget.onOpen(ShellDestination.recipes),
                  cooking: FutureBuilder<List<CookingSession>>(
                    future: _sessions,
                    builder: (context, snap) {
                      final active = [
                        for (final s in snap.data ?? const <CookingSession>[])
                          if (recipes[s.recipeId] != null) (s, recipes[s.recipeId]!),
                      ];
                      if (active.isEmpty) return const SizedBox(height: 4);
                      final (session, recipe) = active.first;
                      return Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: CookingNowCard(
                            key: Key('continue_${recipe.id}'), recipe: recipe, session: session, onTap: () => _continue(recipe)),
                      );
                    },
                  ),
                ),
                // Thông báo chung và lối vào quản trị (spec 007); tự ẩn khi không có / không phải quản trị viên.
                const AnnouncementBanner(padding: EdgeInsets.fromLTRB(20, 16, 20, 0)),
                const AdminHomeCard(),

                // --- Danh mục: thẻ công thức, ô emoji pastel; bấm để lọc ở tab Công thức ---
                if (categories.isNotEmpty) ...[
                  SectionTitle('home.categories'.tr(),
                      action: 'home.see_all'.tr(), onAction: () => widget.onOpen(ShellDestination.recipes)),
                  SizedBox(
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final tag = categories[i];
                        return PastelTile(
                          key: Key('category_${tag.key}'),
                          emoji: categoryEmoji(tag.label),
                          label: tag.label,
                          color: c.pastels[i % c.pastels.length],
                          onTap: () {
                            final list = context.read<RecipeListProvider>()..clearFilters();
                            list.toggleTag(tag.key);
                            widget.onOpen(ShellDestination.recipes);
                          },
                        );
                      },
                    ),
                  ),
                ],

                // --- Nấu từ tủ lạnh (spec 011) ---
            if (fridge.isNotEmpty) ...[
              SectionTitle('home.from_fridge'.tr(), action: 'home.see_all'.tr(), onAction: () => widget.onOpen(ShellDestination.fridge)),
              FridgeSuggestionStrip(key: const Key('home_fridge'), matches: fridge, padding: const EdgeInsets.symmetric(horizontal: 20)),
            ],

            // --- Hôm nay ăn gì ---
                SectionTitle('home.today'.tr(), action: 'home.plan_now'.tr(), onAction: () => widget.onOpen(ShellDestination.planner)),
                if (today.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SoftCard(
                      key: const Key('today_empty'),
                      onTap: () => widget.onOpen(ShellDestination.planner),
                      child: Row(children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(color: c.lavender, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.center,
                          child: const Text('🗓️', style: TextStyle(fontSize: 26)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Text('home.today_empty'.tr(), style: theme.textTheme.bodyLarge)),
                        Icon(Icons.chevron_right_rounded, color: c.gray),
                      ]),
                    ),
                  )
                else
                  SizedBox(
                    height: 210,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: today.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => TodayMealTile(
                        key: Key('today_${today[i].id}'),
                        entry: today[i],
                        recipe: recipes[today[i].recipeId],
                        onTap: recipes[today[i].recipeId] == null ? null : () => _openDetail(today[i].recipeId),
                      ),
                    ),
                  ),

                // --- Gợi ý ---
                if (suggestions.isEmpty) ...[
                  SectionTitle('home.suggestions'.tr()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SoftCard(
                      child: Column(
                        children: [
                          const Text('🍳', style: TextStyle(fontSize: 40)),
                          const SizedBox(height: 8),
                          Text('home.empty_recipes'.tr(), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            key: const Key('home_add_recipe'),
                            onPressed: () => Navigator.push(context, RecipeEditorScreen.route(context)),
                            icon: const Icon(Icons.add_rounded),
                            label: Text('home.add_recipe'.tr()),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  SectionTitle('home.suggestions'.tr(),
                      action: 'home.see_all'.tr(), onAction: () => widget.onOpen(ShellDestination.recipes)),
                  SizedBox(
                    height: 250,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: suggestions.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => SuggestionCard(
                        key: Key('suggest_${suggestions[i].id}'),
                        recipe: suggestions[i],
                        tint: c.pastels[i % c.pastels.length],
                        onTap: () => _openDetail(suggestions[i].id),
                      ),
                    ),
                  ),
                ],

                // --- Tuần này: ba ô số liệu pastel ---
                SectionTitle('home.week'.tr()),
                WeekStats(week: weekCount, toBuy: toBuy, recipes: recipeList.recipes.length, onOpen: widget.onOpen),
                const SizedBox(height: 24),
              ],
            ),
          ),
          // Nền sau thanh trạng thái, chỉ hiện khi đã cuộn.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _scrolled ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: ColoredBox(color: c.groupedBackground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
