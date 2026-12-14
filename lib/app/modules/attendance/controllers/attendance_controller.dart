import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:student_management_system/data/models/attendance_model.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class AttendanceController extends GetxController {
  AttendanceController({
    required this._attendanceRepository,
    required this._studentRepository,
  });

  final AttendanceRepository _attendanceRepository;
  final StudentRepository _studentRepository;

  final RxList<StudentModel> students = <StudentModel>[].obs;
  final RxList<AttendanceModel> attendanceRecords = <AttendanceModel>[].obs;
  final RxList<AttendanceModel> allAttendanceRecords = <AttendanceModel>[].obs;
  final RxList<AttendanceModel> studentHistory = <AttendanceModel>[].obs;
  final Rxn<DateTime> selectedDate = Rxn<DateTime>(
    attendanceDateOnly(DateTime.now()),
  );
  final Rxn<DateTime> selectedHistoryDate = Rxn<DateTime>();
  final RxString searchQuery = ''.obs;
  final Rx<AttendanceStatistics> statistics = Rx<AttendanceStatistics>(
    const AttendanceStatistics(total: 0, present: 0, absent: 0, late: 0),
  );
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isHistoryLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString historyErrorMessage = RxnString();
  final RxMap<String, String> draftStatuses = <String, String>{}.obs;
  final TextEditingController searchTextController = TextEditingController();

  int _listedStudentCount = 0;
  int _loadVersion = 0;

  int get listedStudentCount => _listedStudentCount;
  AttendanceRepository get attendanceRepository => _attendanceRepository;

  Future<AttendanceResult<AttendanceModel>> updateHistoricalAttendance(
    AttendanceModel record,
  ) async {
    final result = await _attendanceRepository.updateAttendance(record);
    if (result.isSuccess && result.data != null) {
      final updated = result.data!;
      final studentIndex = studentHistory.indexWhere(
        (item) => item.id == updated.id,
      );
      if (studentIndex >= 0) {
        studentHistory[studentIndex] = updated;
      }
      final dateIndex = attendanceRecords.indexWhere(
        (item) => item.id == updated.id,
      );
      if (dateIndex >= 0) {
        attendanceRecords[dateIndex] = updated;
        _updateStatistics();
      }
      await loadAllAttendance();
    }
    return result;
  }

  List<StudentModel> get filteredStudents {
    final query = searchQuery.value.trim().toLowerCase();
    return students
        .where((student) {
          return query.isEmpty ||
              student.fullName.toLowerCase().contains(query) ||
              student.registrationNumber.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    unawaited(loadSelectedDate());
    unawaited(loadAllAttendance());
  }

  @override
  void onClose() {
    searchTextController.dispose();
    super.onClose();
  }

  Future<void> loadSelectedDate() async {
    final version = ++_loadVersion;
    final date = selectedDate.value;
    if (date == null) {
      errorMessage.value = 'Select a valid attendance date.';
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final studentsResult = await _studentRepository.getAllStudents();
      if (!studentsResult.isSuccess) {
        if (version == _loadVersion) {
          errorMessage.value =
              studentsResult.error ?? 'Could not load students.';
        }
        return;
      }

      final attendanceResult = await _attendanceRepository.getAttendanceByDate(
        date,
      );
      if (!attendanceResult.isSuccess) {
        if (version == _loadVersion) {
          errorMessage.value =
              attendanceResult.error ?? 'Could not load attendance.';
        }
        return;
      }

      if (version != _loadVersion) {
        return;
      }
      students.assignAll(studentsResult.data ?? <StudentModel>[]);
      attendanceRecords.assignAll(attendanceResult.data ?? <AttendanceModel>[]);
      _listedStudentCount = students.length;
      final savedByStudent = <String, AttendanceModel>{
        for (final record in attendanceRecords) record.studentId: record,
      };
      draftStatuses.assignAll(<String, String>{
        for (final student in students)
          student.id:
              savedByStudent[student.id]?.status ?? AttendanceModel.absent,
      });
      _updateStatistics();
      update(['attendance-summary']);
    } finally {
      if (version == _loadVersion) {
        isLoading.value = false;
      }
    }
  }

  Future<void> selectDate(DateTime date) async {
    selectedDate.value = attendanceDateOnly(date);
    await loadSelectedDate();
  }

  void selectHistoryDate(DateTime? date) {
    selectedHistoryDate.value = date == null ? null : attendanceDateOnly(date);
  }

  void updateSearch(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchTextController.clear();
    searchQuery.value = '';
  }

  void markStudent(String studentId, String status) {
    if (!AttendanceModel.validStatuses.contains(status) ||
        !students.any((student) => student.id == studentId)) {
      return;
    }
    draftStatuses[studentId] = status;
    _updateStatistics();
  }

  void markAllPresent() {
    for (final student in students) {
      draftStatuses[student.id] = AttendanceModel.present;
    }
    _updateStatistics();
  }

  Future<AttendanceResult<List<AttendanceModel>>> saveAttendance() async {
    if (isSaving.value) {
      return const AttendanceResult<List<AttendanceModel>>.failure(
        'Attendance is already being saved.',
      );
    }
    final date = selectedDate.value;
    if (date == null) {
      return const AttendanceResult<List<AttendanceModel>>.failure(
        'Select a valid attendance date.',
      );
    }
    if (students.isEmpty) {
      return const AttendanceResult<List<AttendanceModel>>.failure(
        'There are no students to mark attendance for.',
      );
    }

    isSaving.value = true;
    try {
      final existingByStudent = <String, AttendanceModel>{
        for (final record in attendanceRecords) record.studentId: record,
      };
      final now = DateTime.now();
      final records = students
          .map((student) {
            final existing = existingByStudent[student.id];
            return AttendanceModel(
              id:
                  existing?.id ??
                  '${_dateKey(date)}_${Uri.encodeComponent(student.id)}',
              studentId: student.id,
              studentName: student.fullName,
              registrationNumber: student.registrationNumber,
              date: attendanceDateOnly(date),
              status: draftStatuses[student.id] ?? AttendanceModel.absent,
              createdAt: existing?.createdAt ?? now,
            );
          })
          .toList(growable: false);
      final result = await _attendanceRepository.saveAttendance(records);
      if (result.isSuccess) {
        attendanceRecords.assignAll(result.data ?? records);
        _updateStatistics();
        await loadAllAttendance();
      }
      return result;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> loadAllAttendance() async {
    isHistoryLoading.value = true;
    historyErrorMessage.value = null;
    try {
      final result = await _attendanceRepository.getAllAttendance();
      if (!result.isSuccess) {
        historyErrorMessage.value =
            result.error ?? 'Could not load attendance history.';
        return;
      }
      allAttendanceRecords.assignAll(result.data ?? <AttendanceModel>[]);
    } finally {
      isHistoryLoading.value = false;
    }
  }

  Future<void> loadStudentHistory(String studentId) async {
    isHistoryLoading.value = true;
    historyErrorMessage.value = null;
    try {
      final result = await _attendanceRepository.getStudentAttendanceHistory(
        studentId,
      );
      if (!result.isSuccess) {
        studentHistory.clear();
        historyErrorMessage.value =
            result.error ?? 'Could not load student attendance history.';
        return;
      }
      studentHistory.assignAll(result.data ?? <AttendanceModel>[]);
    } finally {
      isHistoryLoading.value = false;
    }
  }

  Future<void> refreshStatisticsForDashboard() async {
    final studentsResult = await _studentRepository.getAllStudents();
    if (!studentsResult.isSuccess) {
      errorMessage.value = studentsResult.error ?? 'Could not load students.';
      return;
    }
    final stats = await _attendanceRepository.getAttendanceStatistics(
      DateTime.now(),
      totalStudentCount: studentsResult.data?.length ?? 0,
    );
    if (stats.isSuccess && stats.data != null) {
      statistics.value = stats.data!;
      errorMessage.value = null;
    } else {
      errorMessage.value = stats.error ?? 'Could not load attendance summary.';
    }
  }

  Future<AttendanceResult<AttendanceStatistics>> statisticsForDate(
    DateTime date,
  ) {
    return _attendanceRepository.getAttendanceStatistics(date);
  }

  void _updateStatistics() {
    final present = draftStatuses.values
        .where((status) => status == AttendanceModel.present)
        .length;
    final absent = draftStatuses.values
        .where((status) => status == AttendanceModel.absent)
        .length;
    final late = draftStatuses.values
        .where((status) => status == AttendanceModel.late)
        .length;
    statistics.value = AttendanceStatistics(
      date: selectedDate.value,
      total: students.length,
      present: present,
      absent: absent,
      late: late,
    );
  }
}

String _dateKey(DateTime date) {
  final day = attendanceDateOnly(date);
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
