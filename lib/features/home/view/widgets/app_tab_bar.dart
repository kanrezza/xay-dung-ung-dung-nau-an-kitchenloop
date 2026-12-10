import 'package:flutter/material.dart';

import '../../../../app_theme.dart';

/// Một mục trên thanh tab.
class AppTab {
  const AppTab({required this.key, required this.icon, required this.activeIcon, required this.label});

  final Key key;
  final IconData icon;
  final IconData activeIcon;

  /// Tên tab: không vẽ ra (thanh tab chỉ có icon) nhưng dùng làm nhãn trợ năng và chú thích.
  final String label;
}

/// Thanh tab nổi dạng viên thuốc màu đen (spec 010): chỉ có icon, tab đang chọn là ô tròn trắng.
/// Đặt làm `bottomNavigationBar`; thanh chiếm chỗ riêng nên nút nổi của các màn bên trong không bị che.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.tabs, required this.index, required this.onSelect});

  final List<AppTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 6, 28, 4),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: c.navBar,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final (i, tab) in tabs.indexed)
                Tooltip(
                  message: tab.label,
                  child: Semantics(
                    label: tab.label,
                    selected: i == index,
                    button: true,
                    child: InkResponse(
                      key: tab.key,
                      onTap: () => onSelect(i),
                      radius: 28,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: i == index ? Colors.white : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          i == index ? tab.activeIcon : tab.icon,
                          size: 23,
                          color: i == index ? const Color(0xFF16161A) : const Color(0xFFB4B4BC),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon của 5 tab (bo tròn, nét đầy khi được chọn).
const appTabIcons = [
  (Icons.home_outlined, Icons.home_rounded),
  (Icons.menu_book_outlined, Icons.menu_book_rounded),
  (Icons.calendar_month_outlined, Icons.calendar_month_rounded),
  (Icons.explore_outlined, Icons.explore_rounded),
  (Icons.person_outline_rounded, Icons.person_rounded),
];
