import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../app_theme.dart';

import '../../pantry/view/fridge_screen.dart';
import 'meal_plan_screen.dart';
import 'shopping_list_screen.dart';

/// Tab Kế hoạch (spec 005, 011): ba tab con Thực đơn | Đi chợ | Tủ lạnh.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.subTab, this.now});

  /// Tab con đang chọn (0 = Thực đơn, 1 = Đi chợ); khung chính đổi giá trị này khi mở từ lối tắt.
  final ValueNotifier<int> subTab;
  final DateTime Function()? now;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this, initialIndex: widget.subTab.value);

  @override
  void initState() {
    super.initState();
    widget.subTab.addListener(_onSubTab);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) widget.subTab.value = _tabs.index;
    });
  }

  void _onSubTab() {
    if (_tabs.index != widget.subTab.value) _tabs.animateTo(widget.subTab.value);
  }

  @override
  void dispose() {
    widget.subTab.removeListener(_onSubTab);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: largeTitleAppBar(
        context,
        'plan.title'.tr(),
        // Hai tab con dạng thanh chọn phân đoạn kiểu iOS (spec 008).
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: AnimatedBuilder(
              animation: _tabs,
              builder: (context, _) => SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _tabs.index,
                  onValueChanged: (v) => _tabs.animateTo(v ?? 0),
                  children: {
                    0: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text('plan.tab_meals'.tr(), key: const Key('plan_tab_meals')),
                    ),
                    1: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text('plan.tab_shopping'.tr(), key: const Key('plan_tab_shopping')),
                    ),
                    2: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text('plan.tab_fridge'.tr(), key: const Key('plan_tab_fridge')),
                    ),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          MealPlanScreen(embedded: true, now: widget.now),
          ShoppingListScreen(embedded: true, onOpenPlanner: () => _tabs.animateTo(0)),
          const FridgeScreen(),
        ],
      ),
    );
  }
}
