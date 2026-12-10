import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app_theme.dart';

class MiniStat extends StatelessWidget {
  const MiniStat({super.key, required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Nhóm cài đặt kiểu iOS: tiêu đề xám nhỏ phía trên, các dòng nằm chung một khối trắng,
/// ngăn nhau bằng đường kẻ mảnh thụt vào sau icon.
class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppleColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 6),
            child: Text(title!, style: TextStyle(fontSize: 13, color: c.secondaryLabel)),
          )
        else
          const SizedBox(height: 22),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) Divider(indent: 58, color: c.separator),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Mũi tên ">" xám ở cuối dòng có thể bấm.
class Chevron extends StatelessWidget {
  const Chevron({super.key});

  @override
  Widget build(BuildContext context) => Icon(CupertinoIcons.chevron_forward, size: 18, color: AppleColors.of(context).gray);
}

/// Một dòng chọn bằng thanh phân đoạn (segmented control) kiểu iOS.
class SegmentRow<T extends Object> extends StatelessWidget {
  const SegmentRow({
    super.key,
    required this.icon,
    required this.label,
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  final Widget icon;
  final String label;

  /// Giá trị → (key để test bấm, nhãn).
  final Map<T, (Key, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [icon, const SizedBox(width: 14), Text(label, style: Theme.of(context).textTheme.bodyLarge)]),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<T>(
              groupValue: value,
              onValueChanged: (v) {
                if (v != null) onChanged(v);
              },
              children: {
                for (final e in segments.entries)
                  e.key: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(e.value.$2, key: e.value.$1, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
