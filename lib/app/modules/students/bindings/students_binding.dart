import 'package:get/get.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class StudentsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<StudentsController>(
      () => StudentsController(repository: Get.find<StudentRepository>()),
      fenix: true,
    );
  }
}
