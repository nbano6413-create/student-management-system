import 'package:get/get.dart';
import 'package:student_management_system/app/modules/dashboard/controllers/dashboard_controller.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DashboardController>(
      () => DashboardController(
        attendanceRepository: Get.find<AttendanceRepository>(),
        studentRepository: Get.find<StudentRepository>(),
      ),
    );
  }
}
