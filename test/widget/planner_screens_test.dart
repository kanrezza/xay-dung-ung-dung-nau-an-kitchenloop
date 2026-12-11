import 'package:btl_ltdd/features/stats/models/log_entry.dart';
import 'package:btl_ltdd/features/stats/providers/kitchen_log_provider.dart';
import 'package:btl_ltdd/features/recipes/models/ingredient.dart';
import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';
import 'package:btl_ltdd/features/pantry/providers/pantry_provider.dart';
import 'package:btl_ltdd/features/admin/data/admin_repository.dart';
import 'package:btl_ltdd/features/admin/providers/admin_status_provider.dart';
import 'package:btl_ltdd/features/community/providers/announcement_provider.dart';
import 'package:btl_ltdd/features/community/data/community_repository.dart';
import 'package:btl_ltdd/features/community/providers/community_provider.dart';
import 'package:btl_ltdd/features/account/providers/profile_provider.dart';
import 'package:btl_ltdd/features/account/providers/theme_mode_provider.dart';
import 'package:btl_ltdd/features/community/view/community_screen.dart';
import 'package:btl_ltdd/features/home/view/app_shell.dart';
import 'package:btl_ltdd/features/planner/view/plan_screen.dart';
import 'package:btl_ltdd/features/home/view/shell_destination.dart';
import 'package:btl_ltdd/features/home/view/widgets/recipe_cover.dart';
import 'package:btl_ltdd/features/planner/data/planner_repository.dart';
import 'package:btl_ltdd/features/planner/models/shopping_state.dart';
import 'package:btl_ltdd/features/planner/models/week_plan.dart';
import 'package:btl_ltdd/features/planner/providers/meal_plan_provider.dart';
import 'package:btl_ltdd/features/planner/providers/shopping_provider.dart';
import 'package:btl_ltdd/features/recipes/data/account_actions.dart';
import 'package:btl_ltdd/features/recipes/data/cooking_session_store.dart';
import 'package:btl_ltdd/features/recipes/data/recipe_repository.dart';
import 'package:btl_ltdd/features/recipes/data/screen_awake.dart';
import 'package:btl_ltdd/features/recipes/data/timer_notifier.dart';
import 'package:btl_ltdd/features/recipes/providers/recipe_list_provider.dart';
import 'package:btl_ltdd/features/reminders/data/reminder_prefs.dart';
import 'package:btl_ltdd/features/reminders/providers/daily_reminder_provider.dart';
import 'package:btl_ltdd/features/reminders/view/reminder_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/cooking_fakes.dart';
import '../support/community_fakes.dart';
import '../support/pantry_fakes.dart';
import '../support/planner_fakes.dart';
import '../support/stats_fakes.dart';
import '../support/profile_fakes.dart';
import '../support/reminder_fakes.dart';

Map<String, dynamic> _ing(String id, String name, double? q, String? unit) =>
    {'id': id, 'name': name, 'quantity': q, 'unit': unit, 'isPlaceholder': false};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Thứ 4, 11/11/2026: tuần bắt đầu 9/11, hôm nay là ngày 2 (0 = thứ 2).
  final now = DateTime(2026, 11, 11, 9);
  final week = DateTime(2026, 11, 9);
  late FakeFirebaseFirestore db;
  late FakePlannerRepository planner;
  late FakePantryRepository pantry;
  late FakeKitchenLogRepository logs;
  late FakeReminderNotifier reminders;
  late MemoryReminderPrefs reminderPrefs;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  setUp(() async {
    db = FakeFirebaseFirestore();
    planner = FakePlannerRepository();
    pantry = FakePantryRepository();
    logs = FakeKitchenLogRepository();
    reminders = FakeReminderNotifier();
    reminderPrefs = MemoryReminderPrefs();
    Future<void> recipe(String id, String title, int servings, List<Map<String, dynamic>> ings) =>
        db.collection('recipes').doc(id).set({
          'ownerId': 'alice',
          'title': title,
          'baseServings': servings,
          'imageUrl': '',
          'tags': <String>[],
          'note': '',
          'ingredients': ings,
          'steps': [
            {'id': 's1', 'order': 1, 'text': 'Nấu', 'durationSec': 600, 'isPlaceholder': false},
          ],
          'schemaVersion': 1,
        });
    await recipe('tk', 'Thịt kho trứng', 4, [_ing('a', 'trứng', 4, 'quả'), _ing('b', 'thịt ba chỉ', 500, 'g')]);
    await recipe('tc', 'Trứng chiên', 1, [_ing('a', 'Trứng', 2, 'quả'), _ing('b', 'hành lá', 1, 'nhánh')]);
  });

  Future<void> pumpShell(WidgetTester tester, {ShellDestination tab = ShellDestination.home}) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FirestoreRecipeRepository(firestore: db, auth: MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'alice')));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('vi'), Locale('en')],
          path: 'assets/langs',
          fallbackLocale: const Locale('vi'),
          startLocale: const Locale('vi'),
          saveLocale: false,
          child: Builder(
            builder: (context) => MultiProvider(
              providers: [
                Provider<RecipeRepository>.value(value: repo),
                ChangeNotifierProvider(create: (_) => RecipeListProvider(repository: repo)),
                Provider<PlannerRepository>.value(value: planner),
                ChangeNotifierProvider(create: (_) => MealPlanProvider(repository: planner, now: () => now)),
                ChangeNotifierProxyProvider<MealPlanProvider, ShoppingProvider>(
                  create: (_) => ShoppingProvider(repository: planner),
                  update: (_, plan, shop) => shop!..attachWeek(plan.weekStart),
                ),
                Provider<CommunityRepository>.value(value: FakeCommunityRepository()),
                ChangeNotifierProvider(create: (ctx) => CommunityProvider(repository: ctx.read<CommunityRepository>(), recipes: repo)),
                ChangeNotifierProvider(create: (ctx) => AnnouncementProvider(repository: ctx.read<CommunityRepository>())),
                ChangeNotifierProvider(create: (_) => PantryProvider(repository: pantry, now: () => now)),
                ChangeNotifierProvider(create: (_) => KitchenLogProvider(repository: logs, prefs: MemoryStatsPrefs(), now: () => now)),
                // Nối giống main.dart (spec 013).
                ChangeNotifierProxyProvider3<PantryProvider, MealPlanProvider, RecipeListProvider, DailyReminderProvider>(
                  lazy: false,
                  create: (_) => DailyReminderProvider(
                    notifier: reminders,
                    prefs: reminderPrefs,
                    uid: () => 'alice',
                    text: reminderText,
                    now: () => now,
                    debounce: Duration.zero,
                    observeLifecycle: false,
                  ),
                  update: (_, pantry, plan, recipes, r) => r!
                    ..attach(pantryReady: pantry.hasLoaded, pantry: pantry.items, week: plan.thisWeek, recipes: recipes.recipes),
                ),
                Provider<AdminRepository>.value(value: StubAdminRepository()),
                ChangeNotifierProvider(create: (ctx) => AdminStatusProvider(repository: ctx.read<AdminRepository>())),
                ChangeNotifierProvider(create: (_) => ProfileProvider(repository: FakeProfileRepository())),
                ChangeNotifierProvider(create: (_) => ThemeModeProvider()),
                Provider<CookingSessionStore>.value(value: CookingSessionStore(uidGetter: () => 'alice')),
                Provider<TimerNotifier>.value(value: FakeTimerNotifier()),
                Provider<ScreenAwake>.value(value: FakeScreenAwake()),
                Provider<AccountActions>.value(value: AccountActions(emailGetter: () => 'a@test.dev', signOutCallback: () async {})),
              ],
              child: MaterialApp(
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home: AppShell(loginBuilder: (_) => const Scaffold(), initial: tab),
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('ảnh minh hoạ theo loại món', () {
    test('chọn theo từ khoá xuất hiện sớm nhất trong tên', () {
      expect(dishStyleFor('Thịt kho trứng').icon, Icons.outdoor_grill_outlined);
      expect(dishStyleFor('Trứng chiên hành').icon, Icons.egg_alt_outlined);
      expect(dishStyleFor('Canh chua cá lóc').icon, Icons.soup_kitchen_outlined);
      expect(dishStyleFor('Phở bò').icon, Icons.ramen_dining_outlined);
      expect(dishStyleFor('Gà rán giòn').icon, Icons.kebab_dining_outlined);
      expect(dishStyleFor('Salad ức gà').icon, Icons.eco_outlined);
    });

    test('từ khoá dài thắng khi cùng vị trí; không khớp thì dùng ảnh mặc định', () {
      expect(dishStyleFor('Mì Ý sốt bò').icon, Icons.dinner_dining_outlined);
      expect(dishStyleFor('Cà phê sữa đá').icon, Icons.local_cafe_outlined);
      expect(dishStyleFor('Món bí mật').icon, Icons.restaurant_outlined);
    });
  });

  testWidgets('khung 5 tab: Trang chủ, Công thức, Kế hoạch (Thực đơn | Đi chợ), Cộng đồng, Tài khoản', (tester) async {
    await pumpShell(tester);
    expect(find.byKey(const Key('home_greeting')), findsOneWidget);
    expect(find.text('Chào buổi sáng'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_recipes')));
    await settle(tester);
    expect(find.text('Thịt kho trứng'), findsWidgets);
    await tester.tap(find.byKey(const Key('nav_plan')));
    await settle(tester);
    expect(find.text('Kế hoạch'), findsWidgets);
    expect(find.byKey(const Key('add_0_dinner')), findsOneWidget, reason: 'tab con Thực đơn mở trước');
    await tester.tap(find.byKey(const Key('plan_tab_shopping')));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có gì để mua. Lên thực đơn tuần, danh sách sẽ tự tạo.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('shopping_go_plan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add_0_dinner')), findsOneWidget, reason: 'nút "Mở thực đơn" chuyển về tab con Thực đơn');
    await tester.tap(find.byKey(const Key('nav_account')));
    await settle(tester);
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
  });

  testWidgets('hiệu năng: tab chỉ dựng khi mở lần đầu; tab ẩn tắt hiệu ứng chuyển động', (tester) async {
    await pumpShell(tester);
    expect(find.byType(CommunityScreen, skipOffstage: false), findsNothing, reason: 'chưa mở thì chưa tải cộng đồng');
    expect(find.byType(PlanScreen, skipOffstage: false), findsNothing);
    await tester.tap(find.byKey(const Key('nav_community')));
    await settle(tester);
    expect(find.byType(CommunityScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_home')));
    await settle(tester);
    // Tab Cộng đồng vẫn giữ (không dựng lại), nhưng không còn chạy hiệu ứng.
    final community = find.byType(CommunityScreen, skipOffstage: false);
    expect(community, findsOneWidget);
    expect(TickerMode.valuesOf(tester.element(community)).enabled, isFalse);
    expect(TickerMode.valuesOf(tester.element(find.byKey(const Key('home_greeting')))).enabled, isTrue);
  });

  testWidgets('lối tắt trang chủ mở đúng tab con (Cần mua → Đi chợ); ảnh đại diện mở Tài khoản', (tester) async {
    await pumpShell(tester);
    await tester.tap(find.byKey(const Key('stat_shopping')));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có gì để mua. Lên thực đơn tuần, danh sách sẽ tự tạo.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_home')));
    await settle(tester);
    expect(find.byKey(const Key('avatar_initials')), findsWidgets, reason: 'chưa có ảnh: chữ cái đầu');
    await tester.tap(find.byKey(const Key('open_account')));
    await settle(tester);
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
  });

  testWidgets('thực đơn: thêm món vào bữa tối thứ 4 qua bảng chọn công thức', (tester) async {
    await pumpShell(tester, tab: ShellDestination.planner);
    expect(find.text('Hôm nay'), findsOneWidget, reason: 'thứ 4 được đánh dấu hôm nay');
    await tester.ensureVisible(find.byKey(const Key('add_2_dinner')));
    await tester.tap(find.byKey(const Key('add_2_dinner')));
    await settle(tester);
    expect(find.text('Chọn công thức'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pick_tk')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('add_meal_confirm')));
    await settle(tester);
    final entry = planner.weeks[week]!.entries.single;
    expect([entry.day, entry.slot, entry.recipeId, entry.servings], [2, MealSlot.dinner, 'tk', 4]);
    expect(find.text('Thịt kho trứng'), findsWidgets);
    expect(find.text('4 người'), findsOneWidget);
  });

  testWidgets('trang chủ hiện món hôm nay; đi chợ gộp nguyên liệu và tick đã mua', (tester) async {
    planner.weeks[week] = WeekPlan(weekStart: week, entries: const [
      MealEntry(id: 'e1', day: 2, slot: MealSlot.dinner, recipeId: 'tk', title: 'Thịt kho trứng', servings: 4),
      MealEntry(id: 'e2', day: 3, slot: MealSlot.breakfast, recipeId: 'tc', title: 'Trứng chiên', servings: 1),
    ]);
    planner.shopping[week] = const ShoppingState();
    await pumpShell(tester);
    expect(find.byKey(const Key('today_e1')), findsOneWidget);
    expect(find.byKey(const Key('today_e2')), findsNothing, reason: 'thứ 5 không phải hôm nay');

    await tester.tap(find.byKey(const Key('stat_shopping')));
    await tester.pumpAndSettle();
    expect(find.text('6 quả trứng'), findsOneWidget, reason: '4 + 2 quả gộp lại');
    expect(find.text('500 g thịt ba chỉ'), findsOneWidget);
    expect(find.text('Đã mua 0 / 3'), findsOneWidget);
    await tester.tap(find.text('6 quả trứng'));
    await settle(tester);
    expect(planner.shopping[week]!.checked, {'trung|quả'});
    expect(find.text('Đã mua 1 / 3'), findsOneWidget);
  });

  testWidgets('đi chợ: thêm món lẻ', (tester) async {
    await pumpShell(tester, tab: ShellDestination.shopping);
    await tester.tap(find.byKey(const Key('add_extra')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('extra_name')), 'Giấy bạc');
    await tester.enterText(find.byKey(const Key('extra_quantity')), '2');
    await tester.enterText(find.byKey(const Key('extra_unit')), 'cuộn');
    await tester.tap(find.byKey(const Key('extra_save')));
    await settle(tester);
    expect(planner.shopping[week]!.extras.single.name, 'Giấy bạc');
    expect(find.text('2 cuộn Giấy bạc'), findsOneWidget);
  });

  group('tủ lạnh (spec 011)', () {
    testWidgets('thêm nhanh, gộp món, gợi ý món đủ đồ, xoá', (tester) async {
      await pumpShell(tester, tab: ShellDestination.fridge);
      expect(find.byKey(const Key('fridge_empty')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('fridge_quick')), '3 quả trứng');
      await tester.tap(find.byKey(const Key('fridge_add')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('fridge_quick')), 'hành lá');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(pantry.state.items.map((i) => i.name), ['trứng', 'hành lá']);
      expect(find.text('3 quả trứng'), findsOneWidget);
      // "Trứng chiên" cần trứng + hành lá: đủ đồ; "Thịt kho trứng" thiếu thịt ba chỉ.
      expect(find.byKey(const Key('fridge_suggest_tc')), findsOneWidget);
      expect(find.byKey(const Key('fridge_suggest_tk')), findsOneWidget);
      expect(find.text('Đủ đồ'), findsOneWidget);
      expect(find.text('Thiếu: thịt ba chỉ'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('fridge_quick')), '2 quả Trứng');
      await tester.tap(find.byKey(const Key('fridge_add')));
      await settle(tester);
      expect(find.text('5 quả trứng'), findsOneWidget, reason: 'cùng tên và đơn vị thì cộng dồn');

      final id = pantry.state.items.firstWhere((i) => i.name == 'hành lá').id;
      await tester.tap(find.byKey(Key('pantry_delete_$id')));
      await settle(tester);
      expect(pantry.state.items.map((i) => i.name), ['trứng']);
    });

    testWidgets('nhãn hạn dùng: hết hạn, còn N ngày; băng nhắc món sắp hết hạn', (tester) async {
      pantry.state = PantryState(items: [
        PantryItem(ingredient: const Ingredient(id: 'a', name: 'sữa'), expiresOn: DateTime(2026, 11, 12)),
        PantryItem(ingredient: const Ingredient(id: 'b', name: 'đậu phụ'), expiresOn: DateTime(2026, 11, 9)),
      ]);
      await pumpShell(tester, tab: ShellDestination.fridge);
      expect(find.text('Hết hạn'), findsOneWidget);
      expect(find.text('Còn 1 ngày'), findsOneWidget);
      expect(find.text('2 món sắp hoặc đã hết hạn, nấu sớm nhé.'), findsOneWidget);
    });

    testWidgets('đi chợ: đồ đã mua vào tủ lạnh đúng một lần', (tester) async {
      planner.weeks[week] = WeekPlan(weekStart: week, entries: const [
        MealEntry(id: 'e1', day: 2, slot: MealSlot.dinner, recipeId: 'tc', title: 'Trứng chiên', servings: 1),
      ]);
      planner.shopping[week] = const ShoppingState(checked: {'trung|quả'});
      await pumpShell(tester, tab: ShellDestination.shopping);
      expect(find.text('Cho 1 món đã mua vào tủ lạnh'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shopping_to_fridge')));
      await settle(tester);
      expect(pantry.state.items.single.name, 'Trứng');
      expect(pantry.state.items.single.ingredient.quantity, 2);
      expect(find.byKey(const Key('shopping_to_fridge')), findsNothing, reason: 'đã chuyển rồi thì ẩn nút');
    });
  });

  group('thống kê (spec 012)', () {
    LogEntry cooked(String id, String title, DateTime day, {int servings = 2, double? cost, double? kcal, int rescued = 0}) =>
        LogEntry(id: id, kind: LogKind.cooked, title: title, day: day, servings: servings, cost: cost, kcal: kcal, rescued: rescued);

    testWidgets('Trang chủ có lối tắt "Tuần của bạn"; màn Thống kê: thẻ tuần, ô số liệu, nhật ký, xoá, giá ăn ngoài', (tester) async {
      logs.entries.addAll([
        cooked('a', 'Thịt kho trứng', DateTime(2026, 11, 9), servings: 4, cost: 80000, kcal: 2000, rescued: 2),
        cooked('b', 'Trứng chiên', DateTime(2026, 11, 11), kcal: 400),
        LogEntry(id: 'w', kind: LogKind.wasted, title: 'sữa', day: DateTime(2026, 11, 10), quantity: 1, unit: 'hộp', cost: 9000),
        cooked('old', 'Canh chua', DateTime(2026, 11, 3), cost: 30000),
      ]);
      await pumpShell(tester);
      expect(find.byKey(const Key('home_recap')), findsOneWidget);
      expect(find.text('2 bữa · tiết kiệm 60k · cứu 2 món khỏi thùng rác'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_recap')));
      await settle(tester);
      expect(find.text('Thống kê bếp'), findsOneWidget);
      expect(find.text('bữa nấu ở nhà'), findsOneWidget);
      expect(find.text('🏆 món ruột: Thịt kho trứng'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('box_kcal')), matching: find.text('2.400 kcal')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('box_cost')), matching: find.text('80.000 đ')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('box_saved')), matching: find.text('60.000 đ')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('box_waste')), matching: find.text('9.000 đ')), findsOneWidget);
      expect(find.text('Tiền và tiết kiệm ước tính từ 1 / 2 bữa có giá nguyên liệu.'), findsOneWidget);
      expect(find.byKey(const Key('log_old')), findsNothing, reason: 'bữa tuần trước không hiện ở tuần này');

      await tester.tap(find.byKey(const Key('box_saved')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('eat_out_field')), '50000');
      await tester.tap(find.byKey(const Key('eat_out_save')));
      await settle(tester);
      expect(find.descendant(of: find.byKey(const Key('box_saved')), matching: find.text('120.000 đ')), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const Key('log_delete_w')), 200);
      await tester.tap(find.byKey(const Key('log_delete_w')));
      await settle(tester);
      expect(logs.entries.map((e) => e.id), isNot(contains('w')));
      expect(find.descendant(of: find.byKey(const Key('box_waste')), matching: find.text('0 đ')), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const Key('week_prev')), -200);
      await tester.tap(find.byKey(const Key('week_prev')));
      await settle(tester);
      expect(find.byKey(const Key('log_old')), findsOneWidget);
    });

    testWidgets('tuần chưa có bữa: không có lối tắt ở Trang chủ; màn Thống kê có hướng dẫn', (tester) async {
      await pumpShell(tester);
      expect(find.byKey(const Key('home_recap')), findsNothing);
      await tester.tap(find.byKey(const Key('nav_account')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('stats_entry')));
      await settle(tester);
      expect(find.byKey(const Key('stats_empty')), findsOneWidget);
    });

    testWidgets('xoá món đã hết hạn: "Bỏ đi" ghi vào đồ bỏ phí, "Đã dùng hết" thì không', (tester) async {
      pantry.state = PantryState(items: [
        PantryItem(ingredient: const Ingredient(id: 'm', name: 'trứng', quantity: 4, unit: 'quả'), expiresOn: DateTime(2026, 11, 8)),
        PantryItem(ingredient: const Ingredient(id: 'h', name: 'hành lá'), expiresOn: DateTime(2026, 11, 10)),
        PantryItem(ingredient: const Ingredient(id: 'k', name: 'cà rốt', quantity: 2, unit: 'củ')),
      ]);
      await pumpShell(tester, tab: ShellDestination.fridge);
      await tester.tap(find.byKey(const Key('pantry_delete_m')));
      await tester.pumpAndSettle();
      expect(find.text('"trứng" đã hết hạn'), findsOneWidget);
      await tester.tap(find.byKey(const Key('waste_toss')));
      await settle(tester);
      final w = logs.entries.single;
      expect((w.kind, w.title, w.quantity, w.unit, w.day), (LogKind.wasted, 'trứng', 4.0, 'quả', DateTime(2026, 11, 11)));

      await tester.tap(find.byKey(const Key('pantry_delete_h')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('waste_used')));
      await settle(tester);
      expect(logs.entries.length, 1, reason: 'đã dùng hết thì không tính là bỏ phí');

      await tester.tap(find.byKey(const Key('pantry_delete_k')));
      await settle(tester);
      expect(find.byType(AlertDialog), findsNothing, reason: 'món còn hạn xoá luôn, không hỏi');
      expect(pantry.state.items, isEmpty);
    });
  });

  group('nhắc bếp (spec 013)', () {
    testWidgets('đã bật: mở app là hẹn lời nhắc từ tủ lạnh và thực đơn tuần này', (tester) async {
      reminderPrefs.data['alice'] = const ReminderSettings(enabled: true);
      pantry.state = PantryState(items: [
        PantryItem(ingredient: const Ingredient(id: 'a', name: 'trứng', quantity: 4, unit: 'quả'), expiresOn: DateTime(2026, 11, 12)),
      ]);
      planner.weeks[week] = WeekPlan(weekStart: week, entries: const [
        MealEntry(id: 'e1', day: 3, slot: MealSlot.dinner, recipeId: 'tk', title: 'Thịt kho trứng', servings: 4),
      ]);
      await pumpShell(tester);
      await settle(tester);
      // Hai món cùng thiếu 1 thứ, cùng dùng trứng sắp hết hạn → xếp theo tên (spec 011).
      expect(reminders.last.map((r) => (r.at, r.title, r.body)), [
        (DateTime(2026, 11, 11, 17), 'Trứng sắp hết hạn', 'Thử nấu Thịt kho trứng để dùng kịp đồ sắp hết hạn.'),
        (DateTime(2026, 11, 12, 17), 'Trứng sắp hết hạn', 'Tối nay nấu Thịt kho trứng. Tủ còn thiếu: thịt ba chỉ.'),
      ]);
    });

    testWidgets('chưa bật thì không hẹn gì', (tester) async {
      pantry.state = PantryState(items: [
        PantryItem(ingredient: const Ingredient(id: 'a', name: 'trứng'), expiresOn: DateTime(2026, 11, 12)),
      ]);
      await pumpShell(tester);
      await settle(tester);
      expect(reminders.replaced, isEmpty);
    });
  });
}
