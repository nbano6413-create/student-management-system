import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class StudentsController extends GetxController {
  StudentsController({required this.repository});

  final StudentRepository repository;

  final RxList<StudentModel> students = <StudentModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxnString errorMessage = RxnString();
  final RxString searchQuery = ''.obs;
  final Rxn<String> selectedDepartment = Rxn<String>();
  final Rxn<int> selectedSemester = Rxn<int>();
  final RxMap<String, StudentModel> studentDetails =
      <String, StudentModel>{}.obs;
  final RxSet<String> loadingStudentIds = <String>{}.obs;
  final RxMap<String, String> studentLoadErrors = <String, String>{}.obs;
  final TextEditingController searchTextController = TextEditingController();

  int _studentCount = 0;

  int get studentCount => _studentCount;

  List<String> get departments {
    final values =
        students
            .map((student) => student.department.trim())
            .where((department) => department.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return values;
  }

  List<StudentModel> get filteredStudents {
    final query = searchQuery.value.trim().toLowerCase();
    return students
        .where((student) {
          final matchesQuery =
              query.isEmpty ||
              student.fullName.toLowerCase().contains(query) ||
              student.registrationNumber.toLowerCase().contains(query);
          final matchesDepartment =
              selectedDepartment.value == null ||
              student.department.trim() == selectedDepartment.value;
          final matchesSemester =
              selectedSemester.value == null ||
              student.semester == selectedSemester.value;
          return matchesQuery && matchesDepartment && matchesSemester;
        })
        .toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    unawaited(loadStudents());
  }

  @override
  void onClose() {
    searchTextController.dispose();
    super.onClose();
  }

  Future<void> loadStudents() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await repository.getAllStudents();
      if (!result.isSuccess) {
        errorMessage.value = result.error ?? 'Could not load students.';
        return;
      }
      students.assignAll(result.data ?? <StudentModel>[]);
      _updateStudentCount();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadStudentById(String id) async {
    if (id.trim().isEmpty) {
      studentLoadErrors[id] = 'A valid student ID was not provided.';
      return;
    }
    loadingStudentIds.add(id);
    studentLoadErrors.remove(id);
    try {
      final result = await repository.getStudentById(id);
      if (result.isSuccess && result.data != null) {
        studentDetails[id] = result.data!;
      } else {
        studentDetails.remove(id);
        studentLoadErrors[id] =
            result.error ?? 'Could not retrieve this student.';
      }
    } finally {
      loadingStudentIds.remove(id);
    }
  }

  void updateSearch(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchTextController.clear();
    searchQuery.value = '';
  }

  void clearFilters() {
    selectedDepartment.value = null;
    selectedSemester.value = null;
    clearSearch();
  }

  Future<StudentResult<StudentModel>> addStudent(StudentModel student) async {
    if (isSaving.value) {
      return const StudentResult<StudentModel>.failure(
        'A student update is already in progress.',
      );
    }
    isSaving.value = true;
    try {
      final result = await repository.addStudent(student);
      if (result.isSuccess && result.data != null) {
        students.add(result.data!);
        _updateStudentCount();
      }
      return result;
    } finally {
      isSaving.value = false;
    }
  }

  Future<StudentResult<StudentModel>> updateStudent(
    StudentModel student,
  ) async {
    if (isSaving.value) {
      return const StudentResult<StudentModel>.failure(
        'A student update is already in progress.',
      );
    }
    isSaving.value = true;
    try {
      final result = await repository.updateStudent(student);
      if (result.isSuccess && result.data != null) {
        final index = students.indexWhere(
          (existing) => existing.id == result.data!.id,
        );
        if (index == -1) {
          students.add(result.data!);
        } else {
          students[index] = result.data!;
        }
        studentDetails[result.data!.id] = result.data!;
        _updateStudentCount();
      }
      return result;
    } finally {
      isSaving.value = false;
    }
  }

  Future<StudentResult<bool>> deleteStudent(String id) async {
    if (isSaving.value) {
      return const StudentResult<bool>.failure(
        'A student update is already in progress.',
      );
    }
    isSaving.value = true;
    try {
      final result = await repository.deleteStudent(id);
      if (result.isSuccess) {
        students.removeWhere((student) => student.id == id);
        studentDetails.remove(id);
        studentLoadErrors.remove(id);
        _updateStudentCount();
      }
      return result;
    } finally {
      isSaving.value = false;
    }
  }

  void _updateStudentCount() {
    _studentCount = students.length;
    final department = selectedDepartment.value;
    if (department != null &&
        !students.any((student) => student.department == department)) {
      selectedDepartment.value = null;
    }
    update(['student-summary']);
  }
}
