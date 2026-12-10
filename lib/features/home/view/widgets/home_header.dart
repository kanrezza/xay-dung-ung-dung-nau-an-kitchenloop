import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../app_theme.dart';
import '../../../../ui/soft.dart';
import '../../../account/data/profile_repository.dart';
import '../../../account/view/widgets/user_avatar.dart';

/// Đầu Trang chủ (spec 010): nền chuyển màu cam đào, ảnh đại diện + lời chào + tên, nút thêm công thức,
/// câu hỏi lớn, chỗ cho thẻ "Đang nấu", ô tìm kiếm dạng viên thuốc.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greeting,
    required this.profile,
    required this.onOpenAccount,
    required this.onAddRecipe,
    required this.onSearch,
    required this.cooking,
  });

  final String greeting;
  final UserProfile? profile;
  final VoidCallback onOpenAccount;
  final VoidCallback onAddRecipe;
  final VoidCallback onSearch;

  /// Thẻ món đang nấu dở (hoặc khoảng trống).
  final Widget cooking;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.peach, c.groupedBackground]),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 14, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                key: const Key('open_account'),
                customBorder: const CircleBorder(),
                onTap: onOpenAccount,
                child: UserAvatar(profile: profile, radius: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting, key: const Key('home_greeting'), style: TextStyle(fontSize: 13, color: c.secondaryLabel)),
                    Text(profile?.displayName ?? '',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              CircleButton(key: const Key('home_new_recipe'), icon: Icons.add_rounded, tooltip: 'home.add_recipe'.tr(), onPressed: onAddRecipe),
            ],
          ),
          const SizedBox(height: 22),
          Text('home.subtitle'.tr(), style: theme.textTheme.displaySmall?.copyWith(fontSize: 30)),
          cooking,
          const SizedBox(height: 16),
          // Ô tìm kiếm: chuyển sang tab Công thức.
          Material(
            color: c.card,
            shape: const StadiumBorder(),
            child: InkWell(
              key: const Key('home_search'),
              customBorder: const StadiumBorder(),
              onTap: onSearch,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Row(children: [
                  Icon(Icons.search_rounded, color: c.secondaryLabel),
                  const SizedBox(width: 10),
                  Text('home.search_hint'.tr(), style: TextStyle(color: c.gray, fontSize: 14.5)),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
