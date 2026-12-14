import 'package:flutter_test/flutter_test.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/providers/student_provider.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

void main() {
  group('StudentModel', () {
    test('serializes, deserializes, and copies student fields', () {
      final student = _student();
      final restored = StudentModel.fromJson(student.toJson());

      expect(restored.toJson(), student.toJson());
      expect(student.copyWith(phone: '555-0101').phone, '555-0101');
    });

    test('rejects malformed stored dates', () {
      final json = _student().toJson()..['createdAt'] = 'not-a-date';

      expect(
        () => StudentModel.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('StudentRepository', () {
    late _MemoryStudentDataSource dataSource;
    late StudentRepository repository;

    setUp(() {
      dataSource = _MemoryStudentDataSource();
      repository = StudentRepository(dataSource);
    });

    test('validates input and performs CRUD operations', () async {
      final invalid = await repository.addStudent(_student(fullName: '  '));
      expect(invalid.isSuccess, isFalse);
      expect(invalid.error, 'Full name is required.');
      expect(dataSource.students, isEmpty);

      final added = await repository.addStudent(_student());
      expect(added.isSuccess, isTrue);
      expect(added.data?.fullName, 'Alex Student');

      final listed = await repository.getAllStudents();
      expect(listed.data, hasLength(1));

      final updated = await repository.updateStudent(
        added.data!.copyWith(phone: '555-0199'),
      );
      expect(updated.data?.phone, '555-0199');

      final found = await repository.getStudentById(' student-1 ');
      expect(found.data?.id, 'student-1');

      final deleted = await repository.deleteStudent('student-1');
      expect(deleted.isSuccess, isTrue);
      expect(deleted.data, isTrue);

      final missing = await repository.getStudentById('student-1');
      expect(missing.isSuccess, isFalse);
      expect(missing.error, contains('was not found'));
    });

    test('returns a clear duplicate registration error', () async {
      await repository.addStudent(_student());
      final duplicate = await repository.addStudent(
        _student(id: 'student-2', registrationNumber: ' reg-001 '),
      );

      expect(duplicate.isSuccess, isFalse);
      expect(duplicate.error, contains('already in use'));
    });
  });
}

StudentModel _student({
  String id = 'student-1',
  String fullName = ' Alex Student ',
  String email = ' alex@example.com ',
  String phone = ' 555-0100 ',
  String registrationNumber = ' REG-001 ',
  String department = ' Computer Science ',
}) {
  return StudentModel(
    id: id,
    fullName: fullName,
    email: email,
    phone: phone,
    registrationNumber: registrationNumber,
    department: department,
    semester: 2,
    gender: 'Non-binary',
    createdAt: DateTime.utc(2026, 1, 15),
  );
}

class _MemoryStudentDataSource implements StudentDataSource {
  final List<StudentModel> students = <StudentModel>[];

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
    if (students.any((existing) => existing.id == student.id)) {
      throw DuplicateStudentIdException(student.id);
    }
    if (students.any(
      (existing) =>
          existing.registrationNumber.trim().toLowerCase() ==
          student.registrationNumber.trim().toLowerCase(),
    )) {
      throw DuplicateRegistrationNumberException(student.registrationNumber);
    }
    students.add(student);
  }

  @override
  Future<void> updateStudent(StudentModel student) async {
    final index = students.indexWhere((existing) => existing.id == student.id);
    if (index == -1) {
      throw StudentNotFoundException(student.id);
    }
    students[index] = student;
  }

  @override
  Future<void> deleteStudent(String id) async {
    final index = students.indexWhere((student) => student.id == id);
    if (index == -1) {
      throw StudentNotFoundException(id);
    }
    students.removeAt(index);
  }
}
