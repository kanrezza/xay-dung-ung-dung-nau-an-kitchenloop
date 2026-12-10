import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Bảng màu của app (spec 010, phong cách "hiện đại mềm mại"): nền xám rất nhạt, thẻ trắng bo góc lớn,
/// nút đen dạng viên thuốc, các ô pastel cho danh mục và số liệu, một màu nhấn cam.
class AppleColors {
  const AppleColors._({
    required this.groupedBackground,
    required this.card,
    required this.cardRaised,
    required this.label,
    required this.secondaryLabel,
    required this.separator,
    required this.fill,
    required this.ink,
    required this.onInk,
    required this.orange,
    required this.green,
    required this.red,
    required this.blue,
    required this.indigo,
    required this.pink,
    required this.teal,
    required this.gray,
    required this.peach,
    required this.rose,
    required this.mint,
    required this.lavender,
    required this.butter,
    required this.sky,
    required this.navBar,
  });

  /// Nền trang.
  final Color groupedBackground;

  /// Thẻ trắng trên nền trang.
  final Color card;

  /// Ô nằm trong thẻ (ô số lượng, ô chọn).
  final Color cardRaised;
  final Color label;
  final Color secondaryLabel;
  final Color separator;

  /// Nền ô nhập, nút tròn phụ.
  final Color fill;

  /// Đen: nút chính, chip đang chọn.
  final Color ink;
  final Color onInk;

  /// Màu nhấn cam: tiến độ, liên kết "Xem tất cả", chấm thông báo. Giữ tên cũ để code gọi không đổi.
  final Color orange;
  final Color green;
  final Color red;
  final Color blue;
  final Color indigo;
  final Color pink;
  final Color teal;
  final Color gray;

  /// Các nền pastel cho ô danh mục, ô số liệu, khung ảnh món.
  final Color peach;
  final Color rose;
  final Color mint;
  final Color lavender;
  final Color butter;
  final Color sky;

  /// Thanh tab nổi.
  final Color navBar;

  /// Các nền pastel theo thứ tự, để xoay vòng cho danh sách.
  List<Color> get pastels => [peach, mint, lavender, butter, rose, sky];

  static const light = AppleColors._(
    groupedBackground: Color(0xFFF4F4F6),
    card: Color(0xFFFFFFFF),
    cardRaised: Color(0xFFF4F4F6),
    label: Color(0xFF16161A),
    secondaryLabel: Color(0xFF7C7C85),
    separator: Color(0xFFECECF0),
    fill: Color(0xFFEDEDF1),
    ink: Color(0xFF16161A),
    onInk: Color(0xFFFFFFFF),
    orange: Color(0xFFF47B20),
    green: Color(0xFF2E9B5B),
    red: Color(0xFFE5484D),
    blue: Color(0xFF3E7BFA),
    indigo: Color(0xFF6E56CF),
    pink: Color(0xFFE05A8A),
    teal: Color(0xFF1F9E95),
    gray: Color(0xFF9A9AA3),
    peach: Color(0xFFFFE6D2),
    rose: Color(0xFFFBDCE5),
    mint: Color(0xFFDCF1DF),
    lavender: Color(0xFFE6E0F9),
    butter: Color(0xFFFCEFBE),
    sky: Color(0xFFDCEAF9),
    navBar: Color(0xFF1C1C21),
  );

  static const dark = AppleColors._(
    groupedBackground: Color(0xFF0E0E10),
    card: Color(0xFF1B1B1F),
    cardRaised: Color(0xFF26262B),
    label: Color(0xFFF4F4F6),
    secondaryLabel: Color(0xFF9A9AA3),
    separator: Color(0xFF2C2C31),
    fill: Color(0xFF26262B),
    ink: Color(0xFFF4F4F6),
    onInk: Color(0xFF111114),
    orange: Color(0xFFFF9248),
    green: Color(0xFF4CC27B),
    red: Color(0xFFFF6B6F),
    blue: Color(0xFF6E9BFF),
    indigo: Color(0xFF9C88F0),
    pink: Color(0xFFF07DA8),
    teal: Color(0xFF4CC4BA),
    gray: Color(0xFF7D7D86),
    peach: Color(0xFF3A2A1E),
    rose: Color(0xFF3A2129),
    mint: Color(0xFF1E3324),
    lavender: Color(0xFF2B2640),
    butter: Color(0xFF3A3420),
    sky: Color(0xFF1E2B3D),
    navBar: Color(0xFF2A2A30),
  );

  static AppleColors of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Font chính (Be Vietnam Pro, đóng trong app). Tên cũ "serif" được giữ ở các chỗ gọi tiêu đề lớn.
const displayFamily = 'BeVietnamPro';
const displayFallback = <String>[];

/// Cuộn có độ nảy như iOS trên mọi nền tảng, không có vệt sáng khi kéo quá đầu/cuối của Android.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

/// Giao diện chung (sáng và tối), spec 010. Tách riêng để `main.dart` và bộ chụp ảnh giao diện dùng chung.
ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  final c = dark ? AppleColors.dark : AppleColors.light;
  final scheme = ColorScheme.fromSeed(seedColor: c.orange, brightness: brightness).copyWith(
    primary: c.ink,
    onPrimary: c.onInk,
    primaryContainer: c.peach,
    onPrimaryContainer: c.label,
    secondary: c.gray,
    onSecondary: c.onInk,
    secondaryContainer: c.fill,
    onSecondaryContainer: c.label,
    tertiary: c.orange,
    onTertiary: Colors.white,
    tertiaryContainer: c.peach,
    onTertiaryContainer: dark ? c.orange : const Color(0xFF9A4A0F),
    error: c.red,
    onError: Colors.white,
    errorContainer: c.rose,
    onErrorContainer: dark ? c.red : const Color(0xFFA1262B),
    surface: c.card,
    onSurface: c.label,
    onSurfaceVariant: c.secondaryLabel,
    surfaceDim: c.fill,
    surfaceBright: c.card,
    surfaceContainerLowest: c.card,
    surfaceContainerLow: c.card,
    surfaceContainer: c.groupedBackground,
    surfaceContainerHigh: c.fill,
    surfaceContainerHighest: c.cardRaised,
    outline: c.separator,
    outlineVariant: c.separator,
    inverseSurface: c.ink,
    onInverseSurface: c.onInk,
    inversePrimary: c.orange,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: displayFamily).textTheme;
  TextStyle? heading(TextStyle? s, double size, {double spacing = -0.4}) =>
      s?.copyWith(fontSize: size, fontWeight: FontWeight.w700, letterSpacing: spacing, height: 1.2, color: c.label);
  final text = base.copyWith(
    displaySmall: heading(base.displaySmall, 30, spacing: -0.8),
    headlineMedium: heading(base.headlineMedium, 26, spacing: -0.6),
    headlineSmall: heading(base.headlineSmall, 23, spacing: -0.5),
    titleLarge: heading(base.titleLarge, 19),
    titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
    titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: base.bodyLarge?.copyWith(fontSize: 15.5, height: 1.45),
    bodyMedium: base.bodyMedium?.copyWith(fontSize: 14.5, height: 1.4),
    bodySmall: base.bodySmall?.copyWith(fontSize: 12.5, color: c.secondaryLabel),
    labelLarge: base.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
  );

  final card22 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(22));
  const pill = StadiumBorder();
  final noBorder = OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none);
  const transitions = PageTransitionsTheme(builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
    TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
  });

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: displayFamily,
    textTheme: text,
    scaffoldBackgroundColor: c.groupedBackground,
    canvasColor: c.groupedBackground,
    dividerColor: c.separator,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.fill.withValues(alpha: 0.6),
    hoverColor: c.fill.withValues(alpha: 0.4),
    pageTransitionsTheme: transitions,
    cupertinoOverrideTheme: CupertinoThemeData(brightness: brightness, primaryColor: c.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: c.groupedBackground,
      foregroundColor: c.label,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: c.label),
      actionsIconTheme: IconThemeData(color: c.label),
      titleTextStyle: text.titleMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700, color: c.label),
    ),
    actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => const Icon(Icons.arrow_back_rounded, size: 24)),
    iconTheme: IconThemeData(color: c.label),
    cardTheme: CardThemeData(elevation: 0, color: c.card, shape: card22, margin: EdgeInsets.zero),
    listTileTheme: ListTileThemeData(
      iconColor: c.label,
      tileColor: Colors.transparent,
      titleTextStyle: text.bodyLarge?.copyWith(color: c.label, fontWeight: FontWeight.w500),
      subtitleTextStyle: text.bodySmall,
      minVerticalPadding: 12,
    ),
    dividerTheme: DividerThemeData(color: c.separator, thickness: 1, space: 1),
    // Ô nhập/tìm kiếm: viên thuốc trắng trên nền xám.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: noBorder,
      enabledBorder: noBorder,
      disabledBorder: noBorder,
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: c.ink, width: 1.2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: c.red, width: 1)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: c.red, width: 1.4)),
      hintStyle: TextStyle(color: c.gray),
      labelStyle: TextStyle(color: c.secondaryLabel),
      floatingLabelStyle: TextStyle(color: c.label),
      prefixIconColor: c.secondaryLabel,
      suffixIconColor: c.secondaryLabel,
    ),
    // Chip: viên thuốc trắng; đang chọn thì đen, chữ trắng.
    chipTheme: ChipThemeData(
      shape: pill,
      side: BorderSide.none,
      color: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.card),
      showCheckmark: false,
      labelStyle: text.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? c.onInk : c.label),
      ),
      iconTheme: IconThemeData(color: c.secondaryLabel, size: 16),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.ink,
        foregroundColor: c.onInk,
        minimumSize: const Size(64, 54),
        shape: pill,
        textStyle: text.labelLarge,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.label,
        backgroundColor: c.card,
        side: BorderSide.none,
        minimumSize: const Size(64, 50),
        shape: pill,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.orange, textStyle: text.labelLarge?.copyWith(fontSize: 14)),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: c.label)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.ink,
      foregroundColor: c.onInk,
      elevation: 4,
      highlightElevation: 4,
      shape: pill,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.green : c.fill),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const CircleBorder(),
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.orange : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      side: BorderSide(color: c.gray, width: 1.4),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.orange, linearTrackColor: c.fill, circularTrackColor: Colors.transparent),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: text.titleLarge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: c.separator,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: c.onInk),
      actionTextColor: c.orange,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 0,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.label,
      unselectedLabelColor: c.secondaryLabel,
      indicatorColor: c.ink,
      dividerColor: c.separator,
      labelStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

/// Thanh tiêu đề lớn căn trái cho các tab gốc (Công thức, Kế hoạch, Cộng đồng, Tài khoản).
AppBar largeTitleAppBar(BuildContext context, String title, {List<Widget>? actions, PreferredSizeWidget? bottom}) {
  return AppBar(
    centerTitle: false,
    toolbarHeight: 66,
    titleSpacing: 20,
    title: Text(title),
    titleTextStyle: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 28),
    actions: actions,
    bottom: bottom,
  );
}

/// Icon trong ô vuông bo góc nền nhạt cùng màu (dòng cài đặt, ô số liệu).
class AppleIcon extends StatelessWidget {
  const AppleIcon(this.icon, {super.key, required this.color, this.size = 34});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: size * 0.54),
    );
  }
}
