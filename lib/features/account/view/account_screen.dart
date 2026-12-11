import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../admin/view/admin_screen.dart';
import '../../stats/view/stats_screen.dart';
import '../../community/providers/community_provider.dart';
import '../../planner/providers/meal_plan_provider.dart';
import '../../recipes/data/account_actions.dart';
import '../../recipes/providers/recipe_list_provider.dart';
import '../../reminders/view/reminder_tile.dart';
import '../providers/profile_provider.dart';
import '../providers/theme_mode_provider.dart';
import 'widgets/account_sections.dart';
import 'widgets/profile_dialogs.dart';
import 'widgets/user_avatar.dart';

/// Phiên bản hiển thị ở mục Giới thiệu.
const appVersion = '1.5.0';

/// Tab Tài khoản (spec 005): hồ sơ (ảnh, tên), số liệu, cài đặt, đổi mật khẩu, quản trị, đăng xuất.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.actions, required this.loginBuilder});

  final AccountActions actions;

  /// Màn hình đăng nhập để quay về sau khi đăng xuất.
  final WidgetBuilder loginBuilder;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final Future<bool> _isAdmin = widget.actions.isAdmin();

  @override
  void initState() {
    super.initState();
    // Đếm bài đã chia sẻ cần danh sách cộng đồng.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CommunityProvider>().ensureListening();
    });
  }

  Future<void> _confirmAndSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('account.logout'.tr()),
        content: Text('account.logout_confirm'.tr()),
        actions: [
          TextButton(key: const Key('logout_cancel'), onPressed: () => Navigator.pop(d, false), child: Text('common.cancel'.tr())),
          FilledButton(key: const Key('logout_confirm'), onPressed: () => Navigator.pop(d, true), child: Text('account.logout'.tr())),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.actions.signOut();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true)
        .pushAndRemoveUntil(MaterialPageRoute<void>(builder: widget.loginBuilder), (route) => false);
  }

  Future<void> _changePassword(String email) async {
    final profile = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        icon: const Icon(Icons.lock_reset),
        title: Text('account.change_password'.tr()),
        content: Text('account.change_password_desc'.tr(args: [email])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text('common.cancel'.tr())),
          FilledButton(key: const Key('password_send'), onPressed: () => Navigator.pop(d, true), child: Text('account.send'.tr())),
        ],
      ),
    );
    if (ok != true) return;
    final sent = await profile.sendPasswordReset();
    messenger.showSnackBar(SnackBar(
      content: Text(sent ? 'account.password_sent'.tr(args: [email]) : 'account.password_failed'.tr()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppleColors.of(context);
    final profileProvider = context.watch<ProfileProvider>();
    final profile = profileProvider.profile;
    final email = profile?.email ?? widget.actions.email ?? '';
    final themeMode = context.watch<ThemeModeProvider>();
    final uid = context.watch<CommunityProvider>().currentUid;
    final shared = context.watch<CommunityProvider>().posts.where((p) => p.authorId == uid).length;
    final recipes = context.watch<RecipeListProvider>().recipes.length;
    final week = context.watch<MealPlanProvider>().thisWeek.entries.length;
    final lang = context.locale.languageCode;

    return Scaffold(
      appBar: largeTitleAppBar(context, 'account.title'.tr()),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // --- Hồ sơ ---
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                children: [
                  GestureDetector(
                    key: const Key('change_avatar'),
                    onTap: profileProvider.uploading ? null : () => showAvatarSheet(context),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        UserAvatar(profile: profile, radius: 44),
                        if (profileProvider.uploading)
                          const SizedBox(width: 88, height: 88, child: CircularProgressIndicator(strokeWidth: 3)),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: c.orange,
                            child: const Icon(CupertinoIcons.camera_fill, size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          profile?.displayName ?? '',
                          key: const Key('profile_name'),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        key: const Key('edit_name'),
                        tooltip: 'account.edit_name'.tr(),
                        icon: const Icon(CupertinoIcons.pencil, size: 20),
                        onPressed: () => showRenameDialog(context),
                      ),
                    ],
                  ),
                  Text(email, style: theme.textTheme.bodyMedium?.copyWith(color: c.secondaryLabel)),
                  FutureBuilder<bool>(
                    future: _isAdmin,
                    builder: (context, snap) => snap.data != true
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Chip(
                              key: const Key('admin_badge'),
                              avatar: Icon(CupertinoIcons.checkmark_seal_fill, size: 16, color: scheme.onTertiaryContainer),
                              label: Text('account.admin_badge'.tr()),
                              backgroundColor: scheme.tertiaryContainer,
                              labelStyle: TextStyle(color: scheme.onTertiaryContainer, fontWeight: FontWeight.w600),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                  ),
                  const SizedBox(height: 14),
                  Divider(color: c.separator),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      MiniStat(value: recipes, label: 'account.stat_recipes'.tr()),
                      MiniStat(value: week, label: 'account.stat_week'.tr()),
                      MiniStat(value: shared, label: 'account.stat_shared'.tr()),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // --- Cài đặt ---
          SettingsSection(title: 'account.section_settings'.tr(), children: [
            SegmentRow<String>(
              icon: AppleIcon(CupertinoIcons.globe, color: c.blue),
              label: 'account.language'.tr(),
              value: lang,
              segments: const {'vi': (Key('lang_vi'), 'Tiếng Việt'), 'en': (Key('lang_en'), 'English')},
              onChanged: (code) => widget.actions.setLanguage(context, Locale(code)),
            ),
            SegmentRow<ThemeMode>(
              icon: AppleIcon(CupertinoIcons.moon_fill, color: c.indigo),
              label: 'account.theme'.tr(),
              value: themeMode.mode,
              segments: {
                for (final (mode, key) in [(ThemeMode.system, 'system'), (ThemeMode.light, 'light'), (ThemeMode.dark, 'dark')])
                  mode: (Key('theme_$key'), 'account.theme_$key'.tr()),
              },
              onChanged: themeMode.setMode,
            ),
            const ReminderTile(),
          ]),

          // --- Tài khoản --- (dòng Quản trị chỉ có với quản trị viên, để không thừa vạch ngăn)
          FutureBuilder<bool>(
            future: _isAdmin,
            builder: (context, snap) => SettingsSection(title: 'account.section_account'.tr(), children: [
              ListTile(
                key: const Key('stats_entry'),
                leading: AppleIcon(CupertinoIcons.chart_bar_alt_fill, color: c.orange),
                title: Text('account.stats'.tr()),
                trailing: const Chevron(),
                onTap: () => Navigator.push(context, StatsScreen.route()),
              ),
              ListTile(
                key: const Key('change_password'),
                leading: AppleIcon(CupertinoIcons.lock_fill, color: c.gray),
                title: Text('account.change_password'.tr()),
                trailing: const Chevron(),
                onTap: email.isEmpty ? null : () => _changePassword(email),
              ),
              if (snap.data == true)
                ListTile(
                  key: const Key('admin_entry'),
                  leading: AppleIcon(CupertinoIcons.shield_lefthalf_fill, color: c.indigo),
                  title: Text('account.admin'.tr()),
                  trailing: const Chevron(),
                  onTap: () => Navigator.push(context, AdminScreen.route()),
                ),
            ]),
          ),

          // --- Giới thiệu ---
          SettingsSection(title: 'account.section_about'.tr(), children: [
            ListTile(
              leading: AppleIcon(Icons.restaurant_menu, color: c.orange),
              title: const Text('KitchenLoop'),
              subtitle: Text('account.about_desc'.tr()),
              trailing: Text('account.version'.tr(args: [appVersion]), style: theme.textTheme.bodySmall),
            ),
            ListTile(
              key: const Key('about_author'),
              leading: AppleIcon(CupertinoIcons.person_fill, color: c.teal),
              title: Text('account.about_author'.tr()),
            ),
          ]),

          // --- Đăng xuất: một dòng chữ đỏ như iOS ---
          SettingsSection(children: [
            ListTile(
              key: const Key('logout_button'),
              title: Text('account.logout'.tr(), textAlign: TextAlign.center, style: TextStyle(color: c.red, fontWeight: FontWeight.w500)),
              onTap: _confirmAndSignOut,
            ),
          ]),
        ],
      ),
    );
  }
}
