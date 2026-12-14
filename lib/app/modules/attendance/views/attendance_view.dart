// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/attendance/controllers/attendance_controller.dart';
import 'package:student_management_system/app/modules/attendance/views/widgets/attendance_status_control.dart';
import 'package:student_management_system/app/modules/attendance/views/widgets/attendance_summary_card.dart';
import 'package:student_management_system/app/routes/app_routes.dart';
import 'package:student_management_system/data/models/attendance_model.dart';
import 'package:student_management_system/data/models/student_model.dart';

class AttendanceView extends GetView<AttendanceController> {
  const AttendanceView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            tooltip: 'Attendance history',
            onPressed: () => Get.toNamed(AppRoutes.attendanceHistory),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Obx(() {
              final date = controller.selectedDate.value;
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _AttendanceHeader(
                      controller: controller,
                      date: date,
                      onChooseDate: () => _chooseDate(context),
                      onMarkAllPresent: controller.markAllPresent,
                    ),
                  ),
                  if (controller.students.isNotEmpty &&
                      controller.attendanceRecords.isEmpty)
                    const SliverToBoxAdapter(child: _UnsavedAttendanceNotice()),
                  SliverToBoxAdapter(
                    child: _AttendanceStatistics(controller: controller),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: TextField(
                        controller: controller.searchTextController,
                        onChanged: controller.updateSearch,
                        decoration: InputDecoration(
                          hintText: 'Search by student name or registration',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: controller.searchQuery.value.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: controller.clearSearch,
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _AttendanceList(controller: controller),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Obx(
          () => FilledButton.icon(
            onPressed:
                controller.isLoading.value ||
                    controller.isSaving.value ||
                    controller.students.isEmpty
                ? null
                : () => _confirmSave(context),
            icon: controller.isSaving.value
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              controller.isSaving.value
                  ? 'Saving attendance...'
                  : 'Save attendance',
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseDate(BuildContext context) async {
    final current = controller.selectedDate.value ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Choose attendance date',
    );
    if (selected != null) {
      await controller.selectDate(selected);
    }
  }

  Future<void> _confirmSave(BuildContext context) async {
    final date = controller.selectedDate.value;
    if (date == null) {
      return;
    }
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        icon: const Icon(Icons.fact_check_outlined),
        title: const Text('Save attendance?'),
        content: Text(
          'Save attendance for ${_formatDate(date)}? Existing records for this '
          'date will be updated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Review'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Save'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
    if (confirmed != true) {
      return;
    }

    final result = await controller.saveAttendance();
    if (result.isSuccess) {
      Get.snackbar(
        'Attendance saved',
        'Attendance for ${_formatDate(date)} has been saved.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } else {
      Get.snackbar(
        'Unable to save attendance',
        result.error ?? 'Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
    }
  }
}

class _AttendanceHeader extends StatelessWidget {
  const _AttendanceHeader({
    required this.controller,
    required this.date,
    required this.onChooseDate,
    required this.onMarkAllPresent,
  });

  final AttendanceController controller;
  final DateTime? date;
  final VoidCallback onChooseDate;
  final VoidCallback onMarkAllPresent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dateWidget = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date != null && _isToday(date!)
                    ? "Today's attendance"
                    : 'Attendance for',
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                date == null ? 'Date unavailable' : _formatDate(date!),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          );
          final scheduledCount = GetBuilder<AttendanceController>(
            id: 'attendance-summary',
            builder: (controller) => Text(
              '${controller.listedStudentCount} students scheduled',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          );
          final actions = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onChooseDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('Change date'),
              ),
              FilledButton.tonalIcon(
                onPressed: onMarkAllPresent,
                icon: const Icon(Icons.done_all),
                label: const Text('Mark all present'),
              ),
            ],
          );

          if (constraints.maxWidth < 850) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                dateWidget,
                const SizedBox(height: 4),
                scheduledCount,
                const SizedBox(height: 12),
                actions,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: dateWidget),
              scheduledCount,
              const SizedBox(width: 16),
              actions,
            ],
          );
        },
      ),
    );
  }
}

class _UnsavedAttendanceNotice extends StatelessWidget {
  const _UnsavedAttendanceNotice();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        color: colors.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: colors.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No attendance has been saved for this date yet. '
                  'Choose each status, then save.',
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceStatistics extends StatelessWidget {
  const _AttendanceStatistics({required this.controller});

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stats = controller.statistics.value;
      final cards = <AttendanceSummaryCard>[
        AttendanceSummaryCard(
          title: 'Total students',
          value: '${stats.total}',
          icon: Icons.groups_outlined,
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
        AttendanceSummaryCard(
          title: 'Attendance rate',
          value: '${stats.percentage.toStringAsFixed(0)}%',
          icon: Icons.percent,
          color: Theme.of(context).colorScheme.tertiary,
        ),
      ];

      return LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 900
              ? 5
              : constraints.maxWidth > 560
              ? 3
              : 2;
          final itemWidth =
              (constraints.maxWidth - ((columns - 1) * 8)) / columns;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 2,
              children: cards
                  .map((card) => SizedBox(width: itemWidth, child: card))
                  .toList(growable: false),
            ),
          );
        },
      );
    });
  }
}

class _AttendanceList extends StatelessWidget {
  const _AttendanceList({required this.controller});

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      final error = controller.errorMessage.value;
      if (error != null) {
        return _AttendanceMessage(
          icon: Icons.error_outline,
          title: 'Could not load attendance',
          message: error,
          action: TextButton.icon(
            onPressed: controller.loadSelectedDate,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        );
      }
      if (controller.students.isEmpty) {
        return const _AttendanceMessage(
          icon: Icons.groups_outlined,
          title: 'No students to mark',
          message: 'Add students to your directory before taking attendance.',
        );
      }
      final visible = controller.filteredStudents;
      if (visible.isEmpty) {
        return _AttendanceMessage(
          icon: Icons.search_off,
          title: 'No matching students',
          message: 'Try a different name or registration number.',
          action: TextButton(
            onPressed: controller.clearSearch,
            child: const Text('Clear search'),
          ),
        );
      }

      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        itemCount: visible.length,
        separatorBuilder: (context, index) => const SizedBox(height: 4),
        itemBuilder: (context, index) {
          final student = visible[index];
          return _AttendanceStudentCard(
            student: student,
            status:
                controller.draftStatuses[student.id] ?? AttendanceModel.absent,
            onStatusChanged: (status) =>
                controller.markStudent(student.id, status),
            onHistory: () => Get.toNamed(
              AppRoutes.attendanceStudentHistory,
              arguments: student.id,
            ),
          );
        },
      );
    });
  }
}

class _AttendanceStudentCard extends StatelessWidget {
  const _AttendanceStudentCard({
    required this.student,
    required this.status,
    required this.onStatusChanged,
    required this.onHistory,
  });

  final StudentModel student;
  final String status;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  child: Text(
                    student.fullName.trim().isEmpty
                        ? '?'
                        : student.fullName.trim()[0].toUpperCase(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${student.registrationNumber} · '
                        '${student.department} · Semester ${student.semester}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'View student attendance history',
                  onPressed: onHistory,
                  icon: const Icon(Icons.history),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AttendanceStatusControl(
              status: status,
              onChanged: onStatusChanged,
              compact: MediaQuery.sizeOf(context).width < 430,
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceMessage extends StatelessWidget {
  const _AttendanceMessage({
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
    final textTheme = Theme.of(context).textTheme;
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
              style: textTheme.titleLarge,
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

bool _isToday(DateTime date) {
  final now = DateTime.now();
  return date.year == now.year &&
      date.month == now.month &&
      date.day == now.day;
}
