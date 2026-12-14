import 'package:get/get.dart';
import 'package:student_management_system/app/modules/attendance/bindings/attendance_binding.dart';
import 'package:student_management_system/app/modules/attendance/views/attendance_history_view.dart';
import 'package:student_management_system/app/modules/attendance/views/attendance_view.dart';
import 'package:student_management_system/app/modules/dashboard/bindings/dashboard_binding.dart';
import 'package:student_management_system/app/modules/dashboard/views/dashboard_view.dart';
import 'package:student_management_system/app/modules/students/bindings/students_binding.dart';
import 'package:student_management_system/app/modules/students/views/add_student_view.dart';
import 'package:student_management_system/app/modules/students/views/edit_student_view.dart';
import 'package:student_management_system/app/modules/students/views/student_details_view.dart';
import 'package:student_management_system/app/modules/students/views/students_view.dart';
import 'package:student_management_system/app/routes/app_routes.dart';

abstract final class AppPages {
  static final List<GetPage> pages = <GetPage>[
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),
    GetPage(
      name: AppRoutes.students,
      page: () => const StudentsView(),
      binding: StudentsBinding(),
    ),
    GetPage(
      name: AppRoutes.addStudent,
      page: () => const AddStudentView(),
      binding: StudentsBinding(),
    ),
    GetPage(
      name: AppRoutes.editStudent,
      page: () => EditStudentView(studentId: _studentIdFromArguments()),
      binding: StudentsBinding(),
    ),
    GetPage(
      name: AppRoutes.studentDetails,
      page: () => StudentDetailsView(studentId: _studentIdFromArguments()),
      binding: StudentsBinding(),
    ),
    GetPage(
      name: AppRoutes.attendance,
      page: () => const AttendanceView(),
      binding: AttendanceBinding(),
    ),
    GetPage(
      name: AppRoutes.attendanceHistory,
      page: () => const AttendanceHistoryView(),
      binding: AttendanceBinding(),
    ),
    GetPage(
      name: AppRoutes.attendanceStudentHistory,
      page: () => AttendanceHistoryView(studentId: _studentIdFromArguments()),
      binding: AttendanceBinding(),
    ),
  ];

  static String? _studentIdFromArguments() {
    final arguments = Get.arguments;
    if (arguments is String && arguments.trim().isNotEmpty) {
      return arguments.trim();
    }
    return null;
  }
}
