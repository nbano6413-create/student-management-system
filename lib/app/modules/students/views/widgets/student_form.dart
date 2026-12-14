// GetX screens use Flutter Material widgets and ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';
import 'package:student_management_system/data/models/student_model.dart';

class StudentForm extends StatefulWidget {
  const StudentForm({this.student, super.key});

  final StudentModel? student;

  @override
  State<StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<StudentForm> {
  static const List<String> _departments = <String>[
    'Arts and Humanities',
    'Business Administration',
    'Computer Science',
    'Engineering',
    'Law',
    'Medicine',
    'Science',
  ];
  static const List<String> _genders = <String>[
    'Female',
    'Male',
    'Non-binary',
    'Prefer not to say',
  ];

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _registrationNumberController = TextEditingController();

  late final StudentsController _studentsController =
      Get.find<StudentsController>();
  late final List<String> _departmentOptions;
  late final List<String> _genderOptions;
  String? _selectedDepartment;
  int? _selectedSemester;
  String? _selectedGender;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _fullNameController.text = student?.fullName ?? '';
    _emailController.text = student?.email ?? '';
    _phoneController.text = student?.phone ?? '';
    _registrationNumberController.text = student?.registrationNumber ?? '';

    _departmentOptions = <String>[
      ..._departments,
      if (student != null &&
          student.department.isNotEmpty &&
          !_departments.contains(student.department))
        student.department,
    ];
    _genderOptions = <String>[
      ..._genders,
      if (student != null &&
          student.gender.isNotEmpty &&
          !_genders.contains(student.gender))
        student.gender,
    ];
    _selectedDepartment = student?.department.isNotEmpty == true
        ? student!.department
        : null;
    _selectedSemester =
        student != null && student.semester >= 1 && student.semester <= 8
        ? student.semester
        : null;
    _selectedGender = student?.gender.isNotEmpty == true
        ? student!.gender
        : null;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _registrationNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          TextFormField(
            controller: _fullNameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.name],
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: _requiredValidator('Full name'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: _emailValidator,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.telephoneNumber],
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+() .-]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Phone',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: _phoneValidator,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _registrationNumberController,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Registration Number',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: _requiredValidator('Registration number'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedDepartment,
            decoration: const InputDecoration(
              labelText: 'Department',
              prefixIcon: Icon(Icons.account_balance_outlined),
            ),
            items: _departmentOptions
                .map(
                  (department) => DropdownMenuItem<String>(
                    value: department,
                    child: Text(department),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) => _selectedDepartment = value,
            validator: (value) =>
                value == null || value.isEmpty ? 'Select a department.' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _selectedSemester,
            decoration: const InputDecoration(
              labelText: 'Semester',
              prefixIcon: Icon(Icons.school_outlined),
            ),
            items: List<DropdownMenuItem<int>>.generate(
              8,
              (index) => DropdownMenuItem<int>(
                value: index + 1,
                child: Text('Semester ${index + 1}'),
              ),
            ),
            onChanged: (value) => _selectedSemester = value,
            validator: (value) => value == null ? 'Select a semester.' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedGender,
            decoration: const InputDecoration(
              labelText: 'Gender',
              prefixIcon: Icon(Icons.wc_outlined),
            ),
            items: _genderOptions
                .map(
                  (gender) => DropdownMenuItem<String>(
                    value: gender,
                    child: Text(gender),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) => _selectedGender = value,
            validator: (value) =>
                value == null || value.isEmpty ? 'Select a gender.' : null,
          ),
          const SizedBox(height: 28),
          Obx(() {
            final isSaving = _studentsController.isSaving.value;
            return SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: isSaving ? null : _submit,
                icon: isSaving
                    ? SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Icon(
                        widget.student == null
                            ? Icons.person_add_alt_1
                            : Icons.save_outlined,
                      ),
                label: Text(
                  isSaving
                      ? 'Saving...'
                      : widget.student == null
                      ? 'Register Student'
                      : 'Save Changes',
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  String? Function(String?) _requiredValidator(String label) {
    return (value) =>
        value == null || value.trim().isEmpty ? '$label is required.' : null;
  }

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email is required.';
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _phoneValidator(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) {
      return 'Phone is required.';
    }
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 ||
        digits.length > 15 ||
        phone.indexOf('+') > 0 ||
        phone.indexOf('+') != phone.lastIndexOf('+')) {
      return 'Enter a phone number with 7 to 15 digits.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final department = _selectedDepartment;
    final semester = _selectedSemester;
    final gender = _selectedGender;
    if (department == null || semester == null || gender == null) {
      return;
    }

    final existing = widget.student;
    final student = StudentModel(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      registrationNumber: _registrationNumberController.text.trim(),
      department: department,
      semester: semester,
      gender: gender,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    final colorScheme = Theme.of(context).colorScheme;
    final result = existing == null
        ? await _studentsController.addStudent(student)
        : await _studentsController.updateStudent(student);

    if (!mounted) {
      return;
    }
    if (result.isSuccess) {
      Get.back(result: true);
      Get.snackbar(
        existing == null ? 'Student registered' : 'Student updated',
        existing == null
            ? '${student.fullName} was added successfully.'
            : 'Changes to ${student.fullName} were saved.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: colorScheme.primary,
        colorText: colorScheme.onPrimary,
      );
    } else {
      Get.snackbar(
        'Unable to save student',
        result.error ?? 'Please check the information and try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
    }
  }
}
