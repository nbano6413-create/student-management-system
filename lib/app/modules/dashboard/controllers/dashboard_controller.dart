import 'dart:async';

import 'package:get/get.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class DashboardController extends GetxController {
  DashboardController({
    required this.attendanceRepository,
    required this.studentRepository,
  });

  final AttendanceRepository attendanceRepository;
  final StudentRepository studentRepository;

  final RxList<StudentModel> students = <StudentModel>[].obs;
  final RxInt totalStudents = 0.obs;
  final Rx<AttendanceStatistics> attendanceStatistics =
      Rx<AttendanceStatistics>(
        const AttendanceStatistics(total: 0, present: 0, absent: 0, late: 0),
      );
  final RxBool isLoading = false.obs;
  final RxBool hasAttendanceToday = false.obs;
  final RxnString studentsError = RxnString();
  final RxnString attendanceError = RxnString();

  int _refreshVersion = 0;

  List<StudentModel> get recentStudents {
    final latest = students.toList()
      ..sort((first, second) {
        final byDate = second.createdAt.compareTo(first.createdAt);
        return byDate != 0 ? byDate : second.id.compareTo(first.id);
      });
    return latest.take(5).toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    unawaited(refreshDashboard());
  }

  Future<void> refreshDashboard() async {
    final version = ++_refreshVersion;
    isLoading.value = true;
    studentsError.value = null;
    attendanceError.value = null;
    try {
      final studentsResult = await studentRepository.getAllStudents();
      var studentCount = totalStudents.value;
      if (!studentsResult.isSuccess) {
        if (version == _refreshVersion) {
          studentsError.value =
              studentsResult.error ?? 'Could not load students.';
          students.clear();
          totalStudents.value = 0;
          studentCount = 0;
          update(['recent-students']);
        }
      } else {
        final loadedStudents = studentsResult.data ?? <StudentModel>[];
        if (version == _refreshVersion) {
          students.assignAll(loadedStudents);
          studentCount = loadedStudents.length;
          totalStudents.value = studentCount;
          update(['recent-students']);
        }
      }

      final today = DateTime.now();
      final dailyRecords = await attendanceRepository.getAttendanceByDate(
        today,
      );
      if (!dailyRecords.isSuccess || dailyRecords.data == null) {
        if (version == _refreshVersion) {
          attendanceError.value =
              dailyRecords.error ?? 'Could not load today\'s attendance.';
        }
        return;
      }
      if (version == _refreshVersion) {
        hasAttendanceToday.value = dailyRecords.data!.isNotEmpty;
      }

      final result = await attendanceRepository.getAttendanceStatistics(
        today,
        totalStudentCount: studentCount,
      );
      if (!result.isSuccess || result.data == null) {
        if (version == _refreshVersion) {
          attendanceError.value =
              result.error ?? 'Could not load attendance statistics.';
        }
        return;
      }
      if (version == _refreshVersion) {
        attendanceStatistics.value = result.data!;
      }
    } finally {
      if (version == _refreshVersion) {
        isLoading.value = false;
      }
    }
  }

  Future<void> loadAttendanceStatistics() => refreshDashboard();

  Future<void> navigateAndRefresh(String route, {Object? arguments}) async {
    await Get.toNamed(route, arguments: arguments);
    await refreshDashboard();
  }

  String get attendanceOverviewMessage {
    final stats = attendanceStatistics.value;
    if (totalStudents.value == 0) {
      return 'Add students to your directory to begin tracking attendance.';
    }
    if (!hasAttendanceToday.value) {
      return 'No attendance has been recorded today. '
          '${stats.total} students are awaiting attendance.';
    }
    return '${stats.present} present, ${stats.absent} absent, '
        '${stats.late} late out of ${stats.total} students.';
  }

  String get dateLabel {
    final now = DateTime.now();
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

    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }
}
