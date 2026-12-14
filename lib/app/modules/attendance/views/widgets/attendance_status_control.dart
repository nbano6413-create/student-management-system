// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:student_management_system/data/models/attendance_model.dart';

class AttendanceStatusControl extends StatelessWidget {
  const AttendanceStatusControl({
    required this.status,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final String status;
  final ValueChanged<String> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final options = <(String, IconData, Color)>[
      (AttendanceModel.present, Icons.check_circle_outline, Colors.green),
      (AttendanceModel.absent, Icons.cancel_outlined, colors.error),
      (AttendanceModel.late, Icons.schedule, Colors.orange.shade800),
    ];

    if (compact) {
      final selected = options.firstWhere(
        (option) => option.$1 == status,
        orElse: () => options[1],
      );
      return PopupMenuButton<String>(
        tooltip: 'Change attendance status',
        initialValue: status,
        onSelected: onChanged,
        itemBuilder: (context) => options
            .map(
              (option) => PopupMenuItem<String>(
                value: option.$1,
                child: Row(
                  children: [
                    Icon(option.$2, color: option.$3),
                    const SizedBox(width: 12),
                    Text(option.$1),
                  ],
                ),
              ),
            )
            .toList(growable: false),
        child: _StatusIndicator(
          label: selected.$1,
          icon: selected.$2,
          color: selected.$3,
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: options
          .map((option) {
            final isSelected = status == option.$1;
            return ChoiceChip(
              avatar: Icon(option.$2, size: 16, color: option.$3),
              label: Text(option.$1),
              selected: isSelected,
              onSelected: (_) => onChanged(option.$1),
              selectedColor: option.$3.withValues(alpha: 0.14),
              side: BorderSide(
                color: isSelected ? option.$3 : colors.outlineVariant,
              ),
              labelStyle: TextStyle(
                color: isSelected ? option.$3 : colors.onSurface,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              visualDensity: VisualDensity.compact,
            );
          })
          .toList(growable: false),
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more, size: 16, color: color),
          ],
        ),
      ),
    );
  }
}
