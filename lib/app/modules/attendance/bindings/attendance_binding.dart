import 'package:get/get.dart';
import 'package:student_management_system/app/modules/attendance/controllers/attendance_controller.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class AttendanceBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AttendanceController>(
      () => AttendanceController(
        attendanceRepository: Get.find<AttendanceRepository>(),
        studentRepository: Get.find<StudentRepository>(),
      ),
      fenix: true,
    );
  }
}
