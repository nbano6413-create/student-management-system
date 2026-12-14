import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:student_management_system/data/providers/attendance_provider.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/providers/student_provider.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<GetStorage>(() => GetStorage(), fenix: true);
    Get.lazyPut<StudentProvider>(
      () => StudentProvider(storage: Get.find<GetStorage>()),
      fenix: true,
    );
    Get.lazyPut<StudentRepository>(
      () => StudentRepository(Get.find<StudentProvider>()),
      fenix: true,
    );
    Get.lazyPut<AttendanceProvider>(
      () => AttendanceProvider(storage: Get.find<GetStorage>()),
      fenix: true,
    );
    Get.lazyPut<AttendanceRepository>(
      () => AttendanceRepository(
        attendanceProvider: Get.find<AttendanceProvider>(),
        studentRepository: Get.find<StudentRepository>(),
      ),
      fenix: true,
    );
  }
}
