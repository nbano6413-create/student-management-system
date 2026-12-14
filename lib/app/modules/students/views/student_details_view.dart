import 'dart:async';

// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';
import 'package:student_management_system/app/routes/app_routes.dart';
import 'package:student_management_system/data/models/student_model.dart';

class StudentDetailsView extends StatefulWidget {
  const StudentDetailsView({required this.studentId, super.key});

  final String? studentId;

  @override
  State<StudentDetailsView> createState() => _StudentDetailsViewState();
}

class _StudentDetailsViewState extends State<StudentDetailsView> {
  late final StudentsController _controller = Get.find<StudentsController>();

  @override
  void initState() {
    super.initState();
    final id = widget.studentId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_controller.loadStudentById(id));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student details')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final id = widget.studentId;
    if (id == null) {
      return const _StudentDetailsError(
        message: 'A valid student ID was not provided.',
      );
    }

    return Obx(() {
      if (_controller.loadingStudentIds.contains(id)) {
        return const Center(child: CircularProgressIndicator());
      }
      final error = _controller.studentLoadErrors[id];
      if (error != null) {
        return _StudentDetailsError(
          message: error,
          onRetry: () => unawaited(_controller.loadStudentById(id)),
        );
      }
      final student = _controller.studentDetails[id];
      if (student == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return _StudentDetails(student: student);
    });
  }
}

class _StudentDetails extends GetView<StudentsController> {
  const _StudentDetails({required this.student});

  final StudentModel student;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  child: Text(
                    student.fullName
                        .trim()
                        .split(RegExp(r'\s+'))
                        .where((part) => part.isNotEmpty)
                        .take(2)
                        .map((part) => part[0].toUpperCase())
                        .join(),
                    style: textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  student.fullName,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  student.registrationNumber,
                  style: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _DetailRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: student.email,
              ),
              _DetailRow(
                icon: Icons.phone_outlined,
                label: 'Phone',
                value: student.phone,
              ),
              _DetailRow(
                icon: Icons.account_balance_outlined,
                label: 'Department',
                value: student.department,
              ),
              _DetailRow(
                icon: Icons.school_outlined,
                label: 'Semester',
                value: 'Semester ${student.semester}',
              ),
              _DetailRow(
                icon: Icons.wc_outlined,
                label: 'Gender',
                value: student.gender,
              ),
              _DetailRow(
                icon: Icons.calendar_today_outlined,
                label: 'Registered',
                value:
                    '${student.createdAt.year}-'
                    '${student.createdAt.month.toString().padLeft(2, '0')}-'
                    '${student.createdAt.day.toString().padLeft(2, '0')}',
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Obx(
          () => Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                onPressed: controller.isSaving.value
                    ? null
                    : () => Get.toNamed(
                        AppRoutes.editStudent,
                        arguments: student.id,
                      ),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
              ),
              FilledButton.tonalIcon(
                onPressed: controller.isSaving.value
                    ? null
                    : () => _confirmDelete(context),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
                style: FilledButton.styleFrom(
                  foregroundColor: colorScheme.error,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        icon: Icon(
          Icons.delete_outline,
          color: Theme.of(context).colorScheme.error,
        ),
        title: const Text('Delete student?'),
        content: Text(
          'This will permanently remove ${student.fullName} from the student '
          'directory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
    if (confirmed != true) {
      return;
    }

    final result = await controller.deleteStudent(student.id);
    if (result.isSuccess) {
      Get.back();
      Get.snackbar(
        'Student deleted',
        '${student.fullName} was removed from the directory.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } else {
      Get.snackbar(
        'Unable to delete student',
        result.error ?? 'Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: colorScheme.primary),
          title: Text(label),
          subtitle: Text(value),
        ),
        if (showDivider) const Divider(height: 1, indent: 72),
      ],
    );
  }
}

class _StudentDetailsError extends StatelessWidget {
  const _StudentDetailsError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_search_outlined, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
