import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../providers/daily_reminder_provider.dart';

/// "08:05" từ số phút trong ngày.
String formatReminderTime(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// Dòng "Nhắc bếp mỗi ngày" trong tab Tài khoản (spec 013): công tắc và chọn giờ nhắc.
class ReminderTile extends StatelessWidget {
  const ReminderTile({super.key});

  Future<void> _toggle(BuildContext context, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<DailyReminderProvider>().setEnabled(on);
    if (!ok && on) messenger.showSnackBar(SnackBar(content: Text('reminder.denied'.tr())));
  }

  Future<void> _pickTime(BuildContext context) async {
    final reminder = context.read<DailyReminderProvider>();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: reminder.minutes ~/ 60, minute: reminder.minutes % 60),
      helpText: 'reminder.pick_time'.tr(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) await reminder.setMinutes(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    final reminder = context.watch<DailyReminderProvider>();
    return ListTile(
      key: const Key('reminder_tile'),
      leading: AppleIcon(CupertinoIcons.bell_fill, color: c.red),
      title: Text('reminder.setting'.tr()),
      subtitle: Text(
        reminder.enabled ? 'reminder.setting_on'.tr(args: [formatReminderTime(reminder.minutes)]) : 'reminder.setting_off'.tr(),
      ),
      trailing: Switch(
        key: const Key('reminder_switch'),
        value: reminder.enabled,
        onChanged: reminder.busy ? null : (on) => _toggle(context, on),
      ),
      onTap: () => _pickTime(context),
    );
  }
}
