import 'dart:async';

// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/attendance/controllers/attendance_controller.dart';
import 'package:student_management_system/app/modules/attendance/views/widgets/attendance_status_control.dart';
import 'package:student_management_system/app/modules/attendance/views/widgets/attendance_summary_card.dart';
import 'package:student_management_system/app/routes/app_routes.dart';
import 'package:student_management_system/data/models/attendance_model.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';

class AttendanceHistoryView extends StatefulWidget {
  const AttendanceHistoryView({this.studentId, super.key});

  final String? studentId;

  @override
  State<AttendanceHistoryView> createState() => _AttendanceHistoryViewState();
}

class _AttendanceHistoryViewState extends State<AttendanceHistoryView> {
  late final AttendanceController _controller =
      Get.find<AttendanceController>();

  @override
  void initState() {
    super.initState();
    final studentId = widget.studentId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (studentId == null) {
        unawaited(_controller.loadAllAttendance());
      } else {
        unawaited(_controller.loadStudentHistory(studentId));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.studentId == null ? 'Attendance history' : 'Student history',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: widget.studentId == null
                ? _buildAllHistory(context)
                : _buildStudentHistory(context, widget.studentId!),
          ),
        ),
      ),
    );
  }

  Widget _buildAllHistory(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Previous attendance',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Obx(() {
                final selected = _controller.selectedHistoryDate.value;
                return Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Filter by date',
                      onPressed: _chooseHistoryDate,
                      icon: const Icon(Icons.calendar_month_outlined),
                    ),
                    if (selected != null)
                      IconButton(
                        tooltip: 'Clear date filter',
                        onPressed: () => _controller.selectHistoryDate(null),
                        icon: const Icon(Icons.filter_alt_off_outlined),
                      ),
                  ],
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: Obx(() {
            if (_controller.isHistoryLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }
            final error = _controller.historyErrorMessage.value;
            if (error != null) {
              return Center(
                child: _HistoryMessage(
                  icon: Icons.error_outline,
                  title: 'Could not load history',
                  message: error,
                  action: TextButton.icon(
                    onPressed: _controller.loadAllAttendance,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ),
              );
            }
            final allRecords = _controller.allAttendanceRecords.toList();
            if (allRecords.isEmpty) {
              return const Center(
                child: _HistoryMessage(
                  icon: Icons.history,
                  title: 'No attendance history',
                  message:
                      'Saved attendance sessions will appear here after you '
                      'mark and save attendance.',
                ),
              );
            }

            final selectedDate = _controller.selectedHistoryDate.value;
            if (selectedDate != null) {
              final records = allRecords
                  .where((record) => _sameDay(record.date, selectedDate))
                  .toList(growable: false);
              if (records.isEmpty) {
                return Center(
                  child: _HistoryMessage(
                    icon: Icons.event_busy_outlined,
                    title: 'No records for this date',
                    message: 'Choose a date with saved attendance.',
                    action: TextButton(
                      onPressed: () => _controller.selectHistoryDate(null),
                      child: const Text('Show all dates'),
                    ),
                  ),
                );
              }
              final stats = _statisticsFor(records, selectedDate);
              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _HistoryStatistics(stats: stats),
                  _DailyRecords(records: records),
                ],
              );
            }

            final grouped = <DateTime, List<AttendanceModel>>{};
            for (final record in allRecords) {
              final date = attendanceDateOnly(record.date);
              grouped.putIfAbsent(date, () => <AttendanceModel>[]);
              grouped[date]!.add(record);
            }
            final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                for (final date in dates)
                  _attendanceDateCard(context, date, grouped[date]!),
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _attendanceDateCard(
    BuildContext context,
    DateTime date,
    List<AttendanceModel> records,
  ) {
    final stats = _statisticsFor(records, date);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.event_available_outlined),
        ),
        title: Text(_formatDate(date)),
        subtitle: Text(
          '${stats.present} present · ${stats.absent} absent · '
          '${stats.late} late · ${stats.percentage.toStringAsFixed(0)}%',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _controller.selectHistoryDate(date),
      ),
    );
  }

  Widget _buildStudentHistory(BuildContext context, String studentId) {
    return Obx(() {
      if (_controller.isHistoryLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      final error = _controller.historyErrorMessage.value;
      if (error != null) {
        return _HistoryMessage(
          icon: Icons.error_outline,
          title: 'Could not load student history',
          message: error,
          action: TextButton.icon(
            onPressed: () => _controller.loadStudentHistory(studentId),
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        );
      }

      final records = _controller.studentHistory.toList();
      if (records.isEmpty) {
        return const _HistoryMessage(
          icon: Icons.history,
          title: 'No attendance records',
          message: 'This student has no saved attendance history yet.',
        );
      }
      final stats = _statisticsFor(records, null);
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    records.first.studentName,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text('${stats.percentage.toStringAsFixed(0)}%'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                AttendanceSummaryCard(
                  title: 'Sessions',
                  value: '${stats.total}',
                  icon: Icons.event_note_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                AttendanceSummaryCard(
                  title: 'Present',
                  value: '${stats.present}',
                  icon: Icons.check_circle_outline,
                  color: Colors.green.shade700,
                ),
                AttendanceSummaryCard(
                  title: 'Absent',
                  value: '${stats.absent}',
                  icon: Icons.cancel_outlined,
                  color: Theme.of(context).colorScheme.error,
                ),
                AttendanceSummaryCard(
                  title: 'Late',
                  value: '${stats.late}',
                  icon: Icons.schedule,
                  color: Colors.orange.shade800,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              separatorBuilder: (context, index) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final record = records[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: Text(_formatDate(record.date)),
                    subtitle: Text(record.registrationNumber),
                    trailing: AttendanceStatusControl(
                      status: record.status,
                      compact: true,
                      onChanged: (status) =>
                          _updateHistoricalStatus(context, record, status),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    });
  }

  Future<void> _chooseHistoryDate() async {
    final selected = _controller.selectedHistoryDate.value;
    final result = await showDatePicker(
      context: context,
      initialDate: selected ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Filter attendance history',
    );
    if (result != null) {
      _controller.selectHistoryDate(result);
    }
  }

  Future<void> _updateHistoricalStatus(
    BuildContext context,
    AttendanceModel record,
    String status,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Update attendance?'),
        content: Text(
          'Change ${record.studentName} to $status on '
          '${_formatDate(record.date)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    if (!mounted) {
      return;
    }
    final result = await _controller.updateHistoricalAttendance(
      record.copyWith(status: status),
    );
    if (!mounted) {
      return;
    }
    if (result.isSuccess && result.data != null) {
      Get.snackbar(
        'Attendance updated',
        'The historical attendance status was updated.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } else {
      Get.snackbar(
        'Unable to update attendance',
        result.error ?? 'Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: colorScheme.error,
        colorText: colorScheme.onError,
      );
    }
  }
}

class _DailyRecords extends StatelessWidget {
  const _DailyRecords({required this.records});

  final List<AttendanceModel> records;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final record in records)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(record.studentName),
                subtitle: Text(record.registrationNumber),
                trailing: _StatusText(status: record.status),
                onTap: () => Get.toNamed(
                  AppRoutes.attendanceStudentHistory,
                  arguments: record.studentId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryStatistics extends StatelessWidget {
  const _HistoryStatistics({required this.stats});

  final AttendanceStatistics stats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          AttendanceSummaryCard(
            title: 'Total',
            value: '${stats.total}',
            icon: Icons.groups_outlined,
            color: colors.primary,
          ),
          AttendanceSummaryCard(
            title: 'Present',
            value: '${stats.present}',
            icon: Icons.check_circle_outline,
            color: Colors.green.shade700,
          ),
          AttendanceSummaryCard(
            title: 'Absent',
            value: '${stats.absent}',
            icon: Icons.cancel_outlined,
            color: colors.error,
          ),
          AttendanceSummaryCard(
            title: 'Late',
            value: '${stats.late}',
            icon: Icons.schedule,
            color: Colors.orange.shade800,
          ),
          AttendanceSummaryCard(
            title: 'Attendance rate',
            value: '${stats.percentage.toStringAsFixed(0)}%',
            icon: Icons.percent,
            color: colors.tertiary,
          ),
        ],
      ),
    );
  }
}

class _StatusText extends StatelessWidget {
  const _StatusText({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      AttendanceModel.present => Colors.green.shade700,
      AttendanceModel.late => Colors.orange.shade800,
      _ => colorScheme.error,
    };
    return Text(
      status,
      style: TextStyle(color: color, fontWeight: FontWeight.w600),
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}

AttendanceStatistics _statisticsFor(
  List<AttendanceModel> records,
  DateTime? date,
) {
  final present = records
      .where((record) => record.status == AttendanceModel.present)
      .length;
  final absent = records
      .where((record) => record.status == AttendanceModel.absent)
      .length;
  final late = records
      .where((record) => record.status == AttendanceModel.late)
      .length;
  return AttendanceStatistics(
    date: date,
    total: records.length,
    present: present,
    absent: absent,
    late: late,
  );
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _formatDate(DateTime date) {
  const months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
