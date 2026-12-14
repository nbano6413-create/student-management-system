import 'dart:async';

// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';
import 'package:student_management_system/app/modules/students/views/widgets/student_form.dart';

class EditStudentView extends StatefulWidget {
  const EditStudentView({required this.studentId, super.key});

  final String? studentId;

  @override
  State<EditStudentView> createState() => _EditStudentViewState();
}

class _EditStudentViewState extends State<EditStudentView> {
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
      appBar: AppBar(title: const Text('Edit student')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final id = widget.studentId;
    if (id == null) {
      return const _StudentLoadError(
        message: 'A valid student ID was not provided.',
      );
    }

    return Obx(() {
      if (_controller.loadingStudentIds.contains(id)) {
        return const Center(child: CircularProgressIndicator());
      }
      final error = _controller.studentLoadErrors[id];
      if (error != null) {
        return _StudentLoadError(
          message: error,
          onRetry: () => unawaited(_controller.loadStudentById(id)),
        );
      }
      final student = _controller.studentDetails[id];
      if (student == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return StudentForm(key: ValueKey(student.id), student: student);
    });
  }
}

class _StudentLoadError extends StatelessWidget {
  const _StudentLoadError({required this.message, this.onRetry});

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
