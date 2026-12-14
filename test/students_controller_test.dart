import 'package:flutter_test/flutter_test.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/providers/student_provider.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

void main() {
  test('search, filters, and deletion update the reactive directory', () async {
    final source = _MemoryStudentDataSource(<StudentModel>[
      _student(
        id: 'student-1',
        fullName: 'Alex Rivera',
        registrationNumber: 'REG-100',
        department: 'Engineering',
        semester: 2,
      ),
      _student(
        id: 'student-2',
        fullName: 'Jordan Lee',
        registrationNumber: 'REG-200',
        department: 'Science',
        semester: 4,
      ),
    ]);
    final controller = StudentsController(
      repository: StudentRepository(source),
    );

    await controller.loadStudents();
    expect(controller.studentCount, 2);

    controller.updateSearch('reg-200');
    expect(controller.filteredStudents.map((student) => student.id), [
      'student-2',
    ]);

    controller.updateSearch('');
    controller.selectedDepartment.value = 'Engineering';
    controller.selectedSemester.value = 2;
    expect(controller.filteredStudents.map((student) => student.id), [
      'student-1',
    ]);

    final deleted = await controller.deleteStudent('student-1');
    expect(deleted.isSuccess, isTrue);
    expect(controller.students.map((student) => student.id), ['student-2']);
    expect(controller.studentCount, 1);
    controller.onClose();
  });
}

StudentModel _student({
  required String id,
  required String fullName,
  required String registrationNumber,
  required String department,
  required int semester,
}) {
  return StudentModel(
    id: id,
    fullName: fullName,
    email: '$id@example.com',
    phone: '5550100',
    registrationNumber: registrationNumber,
    department: department,
    semester: semester,
    gender: 'Prefer not to say',
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

class _MemoryStudentDataSource implements StudentDataSource {
  _MemoryStudentDataSource(this.students);

  final List<StudentModel> students;

  @override
  Future<List<StudentModel>> getAllStudents() async =>
      List<StudentModel>.of(students);

  @override
  Future<StudentModel?> getStudentById(String id) async {
    for (final student in students) {
      if (student.id == id) {
        return student;
      }
    }
    return null;
  }

  @override
  Future<void> addStudent(StudentModel student) async {
    students.add(student);
  }

  @override
  Future<void> updateStudent(StudentModel student) async {
    final index = students.indexWhere((existing) => existing.id == student.id);
    if (index >= 0) {
      students[index] = student;
    }
  }

  @override
  Future<void> deleteStudent(String id) async {
    students.removeWhere((student) => student.id == id);
  }
}
