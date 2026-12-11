import 'dart:async';

import 'package:btl_ltdd/features/home/view/app_shell.dart';
import 'package:btl_ltdd/view/auth/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart'; // 1. MỚI THÊM: Import thư viện

import 'app_theme.dart';
import 'features/account/data/profile_repository.dart';
import 'features/account/providers/profile_provider.dart';
import 'features/account/providers/theme_mode_provider.dart';
import 'features/admin/data/admin_repository.dart';
import 'features/admin/providers/admin_status_provider.dart';
import 'features/community/data/community_repository.dart';
import 'features/community/providers/announcement_provider.dart';
import 'features/community/providers/community_provider.dart';
import 'features/pantry/data/pantry_repository.dart';
import 'features/pantry/providers/pantry_provider.dart';
import 'features/planner/data/planner_repository.dart';
import 'features/stats/data/kitchen_log_repository.dart';
import 'features/stats/providers/kitchen_log_provider.dart';
import 'features/planner/providers/meal_plan_provider.dart';
import 'features/planner/providers/shopping_provider.dart';
import 'features/reminders/data/reminder_notifier.dart';
import 'features/reminders/data/reminder_prefs.dart';
import 'features/reminders/providers/daily_reminder_provider.dart';
import 'features/reminders/view/reminder_text.dart';
import 'services/auth_service.dart';
import 'firebase_options.dart';
import 'features/recipes/data/account_actions.dart';
import 'features/recipes/data/cooking_session_store.dart';
import 'features/recipes/data/legacy_migration_service.dart';
import 'features/recipes/data/screen_awake.dart';
import 'features/recipes/data/timer_notification_service.dart';
import 'features/recipes/data/timer_notifier.dart';
import 'features/recipes/data/recipe_repository.dart';
import 'features/recipes/data/video_compressor.dart';
import 'features/recipes/data/video_repository.dart';
import 'features/recipes/providers/recipe_list_provider.dart';
import 'providers/user_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 2. MỚI THÊM: Khởi tạo dữ liệu đa ngôn ngữ trước khi chạy App
  await EasyLocalization.ensureInitialized();

  // Khởi tạo Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Bật bộ nhớ đệm bền: xem công thức, chế độ nấu... dùng được khi mất mạng,
  // và các thay đổi khi offline được đồng bộ khi có mạng lại.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Firebase Auth tự giữ phiên đăng nhập trên máy (an toàn hơn việc tự lưu mật khẩu).
  // Chờ lần phát đầu tiên để biết phiên cũ đã được khôi phục hay chưa.
  final signedIn = await FirebaseAuth.instance.authStateChanges().first != null;

  // 3. MỚI THÊM: Bọc MyApp bằng EasyLocalization
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('vi'), Locale('en')], // Các ngôn ngữ bạn muốn hỗ trợ
      path: 'assets/langs', // Đường dẫn thư mục chứa 2 file vi.json và en.json
      fallbackLocale: const Locale('vi'), // Ngôn ngữ mặc định nếu máy người dùng dùng tiếng khác
      child: MyApp(signedIn: signedIn),
    ),
  );
  if (signedIn) unawaited(_signOutIfLocked());
}

/// Điều hướng ở cấp app (dùng khi cần đưa người dùng về màn đăng nhập từ ngoài cây widget).
final _navigatorKey = GlobalKey<NavigatorState>();

/// Tài khoản đã bị quản trị viên khoá thì đăng xuất (spec 002, FR-005). Chạy NGẦM sau khi app đã
/// hiện: trước đây app chờ máy chủ trả lời (tới 5 giây khi mạng yếu) rồi mới hiện màn hình đầu.
/// Dữ liệu vẫn an toàn trong lúc chờ vì Firestore rules chặn tài khoản bị khoá.
Future<void> _signOutIfLocked() async {
  if (!await AuthService().isCurrentUserLocked()) return;
  await FirebaseAuth.instance.signOut();
  _navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.signedIn});

  /// Đã có phiên đăng nhập từ lần trước thì vào thẳng danh sách công thức.
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    // Bọc cả ứng dụng trong MultiProvider
    return MultiProvider(
      providers: [
        // --- KitchenLoop: công thức riêng tư theo tài khoản ---
        // RecipeEditorProvider được tạo riêng cho mỗi lần mở màn hình soạn thảo
        // (xem RecipeEditorScreen.route), không đăng ký toàn cục.
        Provider<RecipeRepository>(
          create: (_) => FirestoreRecipeRepository(
            firestore: FirebaseFirestore.instance,
            auth: FirebaseAuth.instance,
            // Không truyền Storage: ảnh công thức lưu trong Firestore (Cloud Storage cần gói trả phí).
          ),
        ),
        // Chuyển công thức dạng cũ (foods) sang dạng có cấu trúc, một lần cho mỗi tài khoản.
        Provider<LegacyMigrationService>(
          create: (_) => LegacyMigrationService(
            firestore: FirebaseFirestore.instance,
            auth: FirebaseAuth.instance,
          ),
        ),
        ChangeNotifierProvider(
          create: (ctx) => RecipeListProvider(
            repository: ctx.read<RecipeRepository>(),
            migrationRunner: ctx.read<LegacyMigrationService>().migrateIfNeeded,
          ),
        ),
        // Thực đơn tuần và danh sách đi chợ (spec 003). Đi chợ theo tuần đang xem trong thực đơn.
        Provider<PlannerRepository>(
          create: (_) => FirestorePlannerRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        ChangeNotifierProvider(create: (ctx) => MealPlanProvider(repository: ctx.read<PlannerRepository>())),
        ChangeNotifierProxyProvider<MealPlanProvider, ShoppingProvider>(
          create: (ctx) => ShoppingProvider(repository: ctx.read<PlannerRepository>()),
          update: (_, plan, shopping) => shopping!..attachWeek(plan.weekStart),
        ),
        // Tủ lạnh và gợi ý món (spec 011).
        Provider<PantryRepository>(
          create: (_) => FirestorePantryRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        ChangeNotifierProvider(create: (ctx) => PantryProvider(repository: ctx.read<PantryRepository>())),
        // Nhật ký bếp và thống kê tuần (spec 012).
        Provider<KitchenLogRepository>(
          create: (_) => FirestoreKitchenLogRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        ChangeNotifierProvider(create: (ctx) => KitchenLogProvider(repository: ctx.read<KitchenLogRepository>())),
        // Nhắc bếp mỗi ngày (spec 013): soạn lại khi tủ lạnh, thực đơn tuần này hoặc sổ công thức đổi.
        // Không lười tạo, để lời nhắc được hẹn lại ngay khi mở app.
        ChangeNotifierProxyProvider3<PantryProvider, MealPlanProvider, RecipeListProvider, DailyReminderProvider>(
          lazy: false,
          create: (_) => DailyReminderProvider(
            notifier: LocalReminderNotifier(),
            prefs: SharedReminderPrefs(),
            uid: () => FirebaseAuth.instance.currentUser?.uid,
            text: reminderText,
          ),
          update: (_, pantry, plan, recipes, reminder) => reminder!
            ..attach(pantryReady: pantry.hasLoaded, pantry: pantry.items, week: plan.thisWeek, recipes: recipes.recipes),
        ),
        // Video hướng dẫn (spec 006): nén rồi cắt mẩu lưu trong Firestore.
        Provider<VideoRepository>(
          create: (_) => FirestoreVideoRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        Provider<VideoCompressor>(create: (_) => NativeVideoCompressor()),
        // Cộng đồng (spec 004): chia sẻ công thức, kiểm duyệt tự động ở firestore.rules.
        Provider<CommunityRepository>(
          create: (_) => FirestoreCommunityRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        ChangeNotifierProvider(
          create: (ctx) => CommunityProvider(repository: ctx.read<CommunityRepository>(), recipes: ctx.read<RecipeRepository>()),
        ),
        // Thông báo chung của quản trị viên (spec 007).
        ChangeNotifierProvider(create: (ctx) => AnnouncementProvider(repository: ctx.read<CommunityRepository>())),
        // Chế độ nấu: phiên nấu dở (cục bộ), báo hết giờ ở nền, giữ màn hình sáng.
        Provider<CookingSessionStore>(
          create: (_) => CookingSessionStore(uidGetter: () => FirebaseAuth.instance.currentUser?.uid),
        ),
        Provider<TimerNotifier>(create: (_) => TimerNotificationService()),
        Provider<ScreenAwake>(create: (_) => const WakelockScreenAwake()),
        // Quản trị tối thiểu (spec 002): chỉ tài khoản có custom claim `admin` dùng được.
        Provider<AdminRepository>(
          create: (_) => FirestoreAdminRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        // Ẩn/hiện công cụ quản trị theo phiên đăng nhập (spec 007).
        ChangeNotifierProvider(create: (ctx) => AdminStatusProvider(repository: ctx.read<AdminRepository>())),
        // Đăng xuất phải huỷ mọi hẹn giờ và lời nhắc của tài khoản đang đăng nhập.
        Provider<AccountActions>(
          create: (ctx) => AccountActions.firebase(
            beforeSignOut: () async {
              final reminder = ctx.read<DailyReminderProvider>();
              await ctx.read<TimerNotifier>().cancelAll();
              reminder.forgetScheduled();
            },
            adminChecker: ctx.read<AdminRepository>().isCurrentUserAdmin,
          ),
        ),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        // Hồ sơ (tên, ảnh đại diện) và chế độ giao diện (spec 005).
        Provider<ProfileRepository>(
          // Ảnh đại diện lưu thẳng trong hồ sơ Firestore (Cloud Storage cần gói trả phí).
          create: (_) => FirebaseProfileRepository(firestore: FirebaseFirestore.instance, auth: FirebaseAuth.instance),
        ),
        ChangeNotifierProvider(create: (ctx) => ProfileProvider(repository: ctx.read<ProfileRepository>())),
        ChangeNotifierProvider(create: (_) => ThemeModeProvider()),
      ],
      child: Builder(
        builder: (context) {
          // Lời nhắc bếp viết theo ngôn ngữ đang chọn.
          context.read<DailyReminderProvider>().setLocale(context.locale.languageCode);
          return MaterialApp(
            navigatorKey: _navigatorKey,
            // 4. MỚI THÊM: Cấu hình để MaterialApp nhận diện ngôn ngữ
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,

            debugShowCheckedModeBanner: false,
            scrollBehavior: const AppScrollBehavior(),
            title: 'KitchenLoop',
            theme: buildAppTheme(),
            darkTheme: buildAppTheme(brightness: Brightness.dark),
            // Theo máy / Sáng / Tối, chọn ở tab Tài khoản và được nhớ trên máy.
            themeMode: context.watch<ThemeModeProvider>().mode,
            home: signedIn ? AppShell(loginBuilder: (_) => const LoginScreen()) : const LoginScreen(),
          );
        },
      ),
    );
  }
}
