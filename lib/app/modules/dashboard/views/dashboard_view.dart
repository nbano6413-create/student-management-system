// Use the Material widgets compatible with GetMaterialApp's Flutter theme.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/attendance/views/widgets/attendance_summary_card.dart';
import 'package:student_management_system/app/modules/dashboard/controllers/dashboard_controller.dart';
import 'package:student_management_system/app/routes/app_routes.dart';
import 'package:student_management_system/data/models/student_model.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Management System'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: controller.refreshDashboard,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WelcomeHeader(
                    dateLabel: controller.dateLabel,
                    onAddStudent: () =>
                        controller.navigateAndRefresh(AppRoutes.addStudent),
                  ),
                  const SizedBox(height: 28),
                  _SectionHeading(
                    title: 'Overview',
                    subtitle: "Today's student and attendance statistics",
                  ),
                  const SizedBox(height: 12),
                  _DashboardStatistics(controller: controller),
                  const SizedBox(height: 28),
                  _AttendanceOverview(controller: controller),
                  const SizedBox(height: 28),
                  _QuickActions(controller: controller),
                  const SizedBox(height: 28),
                  _RecentStudents(controller: controller),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.dateLabel, required this.onAddStudent});

  final String dateLabel;
  final VoidCallback onAddStudent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: <Color>[
            colors.primary,
            colors.primary.withValues(alpha: 0.82),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final welcome = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back',
                style: textTheme.headlineSmall?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your student and attendance workspace.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onPrimary.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: colors.onPrimary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dateLabel,
                    style: textTheme.labelLarge?.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                ],
              ),
            ],
          );
          final action = FilledButton.icon(
            onPressed: onAddStudent,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add student'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.onPrimary,
              foregroundColor: colors.primary,
            ),
          );

          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [welcome, const SizedBox(height: 20), action],
            );
          }
          return Row(
            children: [
              Expanded(child: welcome),
              const SizedBox(width: 16),
              action,
            ],
          );
        },
      ),
    );
  }
}

class _DashboardStatistics extends StatelessWidget {
  const _DashboardStatistics({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Obx(() {
      if (controller.isLoading.value && controller.students.isEmpty) {
        return const _DashboardLoading();
      }
      if (controller.studentsError.value != null &&
          controller.attendanceError.value != null) {
        return _DashboardError(
          message:
              '${controller.studentsError.value}\n'
              '${controller.attendanceError.value}',
          onRetry: controller.refreshDashboard,
        );
      }

      final stats = controller.attendanceStatistics.value;
      final noRecords = !controller.hasAttendanceToday.value;
      final values = <AttendanceSummaryCard>[
        AttendanceSummaryCard(
          title: 'Total students',
          value: '${controller.totalStudents.value}',
          icon: Icons.groups_outlined,
          color: colors.primary,
        ),
        AttendanceSummaryCard(
          title: 'Present today',
          value: noRecords ? '—' : '${stats.present}',
          icon: Icons.check_circle_outline,
          color: Colors.green.shade700,
        ),
        AttendanceSummaryCard(
          title: 'Absent today',
          value: noRecords ? '—' : '${stats.absent}',
          icon: Icons.cancel_outlined,
          color: colors.error,
        ),
        AttendanceSummaryCard(
          title: 'Late today',
          value: noRecords ? '—' : '${stats.late}',
          icon: Icons.schedule,
          color: Colors.orange.shade800,
        ),
        AttendanceSummaryCard(
          title: 'Overall attendance',
          value: noRecords ? '—' : '${stats.percentage.toStringAsFixed(0)}%',
          icon: Icons.percent,
          color: colors.tertiary,
        ),
      ];

      return LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1000
              ? 5
              : constraints.maxWidth >= 700
              ? 3
              : constraints.maxWidth >= 460
              ? 2
              : 1;
          final width = (constraints.maxWidth - ((columns - 1) * 10)) / columns;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (controller.studentsError.value != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    controller.studentsError.value!,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: values
                    .map((card) => SizedBox(width: width, child: card))
                    .toList(growable: false),
              ),
            ],
          );
        },
      );
    });
  }
}

class _AttendanceOverview extends StatelessWidget {
  const _AttendanceOverview({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      final stats = controller.attendanceStatistics.value;
      final rate = stats.percentage.clamp(0.0, 100.0).toDouble();
      final error = controller.attendanceError.value;

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.insights_outlined, color: colors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Today's attendance overview",
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => controller.navigateAndRefresh(
                      AppRoutes.attendanceHistory,
                    ),
                    child: const Text('History'),
                  ),
                ],
              ),
              if (controller.isLoading.value && error == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null)
                _InlineError(
                  message: error,
                  onRetry: controller.refreshDashboard,
                )
              else if (!controller.hasAttendanceToday.value)
                _NoAttendanceNotice(
                  message: controller.attendanceOverviewMessage,
                  onManageAttendance: () =>
                      controller.navigateAndRefresh(AppRoutes.attendance),
                )
              else ...[
                Text(
                  controller.attendanceOverviewMessage,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: rate / 100,
                          minHeight: 12,
                          backgroundColor: colors.surfaceContainerHighest,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${rate.toStringAsFixed(0)}%',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () =>
                        controller.navigateAndRefresh(AppRoutes.attendance),
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: const Text('Manage attendance'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final actions = <_QuickActionData>[
      _QuickActionData(
        title: 'Add student',
        subtitle: 'Register a new student',
        icon: Icons.person_add_alt_1,
        color: colors.primary,
        route: AppRoutes.addStudent,
      ),
      _QuickActionData(
        title: 'View students',
        subtitle: 'Browse student records',
        icon: Icons.groups_outlined,
        color: colors.secondary,
        route: AppRoutes.students,
      ),
      _QuickActionData(
        title: 'Manage attendance',
        subtitle: 'Mark today or another date',
        icon: Icons.fact_check_outlined,
        color: colors.tertiary,
        route: AppRoutes.attendance,
      ),
      _QuickActionData(
        title: 'Attendance history',
        subtitle: 'Review saved attendance',
        icon: Icons.history,
        color: Colors.orange.shade800,
        route: AppRoutes.attendanceHistory,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          title: 'Quick actions',
          subtitle: 'Common tasks, one tap away',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 560
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - ((columns - 1) * 12)) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 4,
              children: actions
                  .map(
                    (action) => SizedBox(
                      width: width,
                      child: _QuickActionCard(
                        action: action,
                        onTap: () =>
                            controller.navigateAndRefresh(action.route),
                      ),
                    ),
                  )
                  .toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.route,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.action, required this.onTap});

  final _QuickActionData action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: action.color.withValues(alpha: 0.12),
                foregroundColor: action.color,
                child: Icon(action.icon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(action.subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentStudents extends StatelessWidget {
  const _RecentStudents({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: _SectionHeading(
                title: 'Recently registered',
                subtitle: 'The latest additions to your directory',
              ),
            ),
            TextButton(
              onPressed: () =>
                  controller.navigateAndRefresh(AppRoutes.students),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GetBuilder<DashboardController>(
          id: 'recent-students',
          builder: (controller) {
            if (controller.studentsError.value != null &&
                controller.students.isEmpty) {
              return _DashboardError(
                message: controller.studentsError.value!,
                onRetry: controller.refreshDashboard,
              );
            }
            if (controller.isLoading.value && controller.students.isEmpty) {
              return const _DashboardLoading();
            }
            final students = controller.recentStudents;
            if (students.isEmpty) {
              return _RecentStudentsEmpty(
                onAddStudent: () =>
                    controller.navigateAndRefresh(AppRoutes.addStudent),
              );
            }
            return Column(
              children: students
                  .map(
                    (student) => _RecentStudentTile(
                      student: student,
                      onTap: () => controller.navigateAndRefresh(
                        AppRoutes.studentDetails,
                        arguments: student.id,
                      ),
                    ),
                  )
                  .toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}

class _RecentStudentTile extends StatelessWidget {
  const _RecentStudentTile({required this.student, required this.onTap});

  final StudentModel student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initials = student.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Text(initials.isEmpty ? '?' : initials),
        ),
        title: Text(
          student.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${student.registrationNumber} · ${student.department}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _RecentStudentsEmpty extends StatelessWidget {
  const _RecentStudentsEmpty({required this.onAddStudent});

  final VoidCallback onAddStudent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_add_alt_1, size: 40, color: colors.primary),
              const SizedBox(height: 12),
              const Text('No students registered yet'),
              const SizedBox(height: 4),
              const Text('Add a student to start building your directory.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onAddStudent,
                icon: const Icon(Icons.add),
                label: const Text('Add student'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: textTheme.bodyMedium),
      ],
    );
  }
}

class _NoAttendanceNotice extends StatelessWidget {
  const _NoAttendanceNotice({
    required this.message,
    required this.onManageAttendance,
  });

  final String message;
  final VoidCallback onManageAttendance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.info_outline, color: colors.onSecondaryContainer),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Text(
                  message,
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
            ],
          ),
          FilledButton.tonal(
            onPressed: onManageAttendance,
            child: const Text('Record attendance'),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(message, style: TextStyle(color: colors.error)),
        ),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(Icons.error_outline, color: colors.error),
        title: const Text('Dashboard data unavailable'),
        subtitle: Text(message),
        trailing: IconButton(
          tooltip: 'Retry',
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
        ),
      ),
    );
  }
}
