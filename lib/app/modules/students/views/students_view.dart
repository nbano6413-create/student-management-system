// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';
import 'package:student_management_system/app/modules/students/views/widgets/student_card.dart';
import 'package:student_management_system/app/modules/students/views/widgets/students_search_field.dart';
import 'package:student_management_system/app/routes/app_routes.dart';

class StudentsView extends GetView<StudentsController> {
  const StudentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Students')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.addStudent),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add student'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GetBuilder<StudentsController>(
                    id: 'student-summary',
                    builder: (controller) => Row(
                      children: [
                        Text(
                          'Student directory',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${controller.studentCount} total',
                          style: textTheme.labelLarge,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const StudentsSearchField(),
                  const SizedBox(height: 12),
                  _StudentFilters(controller: controller),
                  const SizedBox(height: 8),
                  Expanded(child: _StudentList(controller: controller)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentFilters extends StatelessWidget {
  const _StudentFilters({required this.controller});

  final StudentsController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 520 ? constraints.maxWidth : 248.0;
        return Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            SizedBox(
              width: width,
              child: Obx(() {
                final departments = controller.departments;
                return InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      isExpanded: true,
                      value: controller.selectedDepartment.value,
                      hint: const Text('All departments'),
                      items: <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All departments'),
                        ),
                        ...departments.map(
                          (department) => DropdownMenuItem<String?>(
                            value: department,
                            child: Text(
                              department,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          controller.selectedDepartment.value = value,
                    ),
                  ),
                );
              }),
            ),
            SizedBox(
              width: width,
              child: Obx(
                () => InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Semester',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      isExpanded: true,
                      value: controller.selectedSemester.value,
                      hint: const Text('All semesters'),
                      items: <DropdownMenuItem<int?>>[
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('All semesters'),
                        ),
                        ...List<DropdownMenuItem<int?>>.generate(
                          8,
                          (index) => DropdownMenuItem<int?>(
                            value: index + 1,
                            child: Text('Semester ${index + 1}'),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          controller.selectedSemester.value = value,
                    ),
                  ),
                ),
              ),
            ),
            Obx(() {
              final hasFilters =
                  controller.searchQuery.value.isNotEmpty ||
                  controller.selectedDepartment.value != null ||
                  controller.selectedSemester.value != null;
              if (!hasFilters) {
                return const SizedBox.shrink();
              }
              return TextButton.icon(
                onPressed: controller.clearFilters,
                icon: Icon(
                  Icons.filter_alt_off_outlined,
                  color: colorScheme.primary,
                ),
                label: const Text('Clear filters'),
              );
            }),
          ],
        );
      },
    );
  }
}

class _StudentList extends StatelessWidget {
  const _StudentList({required this.controller});

  final StudentsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      final error = controller.errorMessage.value;
      if (error != null) {
        return _StudentListMessage(
          icon: Icons.cloud_off_outlined,
          title: 'Could not load students',
          message: error,
          actionLabel: 'Try again',
          onAction: controller.loadStudents,
        );
      }

      final students = controller.filteredStudents;
      if (students.isEmpty) {
        final hasStudents = controller.students.isNotEmpty;
        return _StudentListMessage(
          icon: hasStudents ? Icons.search_off : Icons.school_outlined,
          title: hasStudents ? 'No matching students' : 'No students yet',
          message: hasStudents
              ? 'Try another search or clear the selected filters.'
              : 'Add a student to start building your directory.',
          actionLabel: hasStudents ? 'Clear filters' : 'Add first student',
          onAction: hasStudents
              ? controller.clearFilters
              : () => Get.toNamed(AppRoutes.addStudent),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        itemCount: students.length,
        separatorBuilder: (context, index) => const SizedBox(height: 4),
        itemBuilder: (context, index) {
          final student = students[index];
          return StudentCard(
            student: student,
            onTap: () =>
                Get.toNamed(AppRoutes.studentDetails, arguments: student.id),
          );
        },
      );
    });
  }
}

class _StudentListMessage extends StatelessWidget {
  const _StudentListMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
