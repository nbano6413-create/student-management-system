import 'package:get_storage/get_storage.dart';
import 'package:student_management_system/data/models/student_model.dart';

abstract interface class StudentDataSource {
  Future<List<StudentModel>> getAllStudents();

  Future<StudentModel?> getStudentById(String id);

  Future<void> addStudent(StudentModel student);

  Future<void> updateStudent(StudentModel student);

  Future<void> deleteStudent(String id);
}

class StudentProvider implements StudentDataSource {
  StudentProvider({GetStorage? storage}) : _storage = storage ?? GetStorage();

  static const String storageKey = 'students';

  final GetStorage _storage;
  Future<void>? _initialization;

  Future<void> _ensureInitialized() {
    return _initialization ??= _storage.initStorage.then<void>((_) {});
  }

  @override
  Future<List<StudentModel>> getAllStudents() async {
    await _ensureInitialized();
    final Object? storedStudents = _storage.read<Object?>(storageKey);
    if (storedStudents == null) {
      return <StudentModel>[];
    }
    if (storedStudents is! List) {
      throw const FormatException('Stored student data must be a list.');
    }

    final students = <StudentModel>[];
    for (var index = 0; index < storedStudents.length; index++) {
      final Object? record = storedStudents[index];
      if (record is! Map) {
        throw FormatException(
          'Stored student at index $index must be an object.',
        );
      }

      final json = <String, dynamic>{};
      record.forEach((Object? key, Object? value) {
        if (key is! String) {
          throw FormatException(
            'Stored student at index $index has a non-string field name.',
          );
        }
        json[key] = value;
      });

      try {
        students.add(StudentModel.fromJson(json));
      } on FormatException catch (error) {
        throw FormatException(
          'Stored student at index $index is invalid: ${error.message}',
        );
      }
    }
    return students;
  }

  @override
  Future<StudentModel?> getStudentById(String id) async {
    final students = await getAllStudents();
    for (final student in students) {
      if (student.id == id) {
        return student;
      }
    }
    return null;
  }

  @override
  Future<void> addStudent(StudentModel student) async {
    final students = await getAllStudents();
    if (students.any((existing) => existing.id == student.id)) {
      throw DuplicateStudentIdException(student.id);
    }
    _ensureRegistrationNumberIsUnique(students, student);
    await _saveStudents(<StudentModel>[...students, student]);
  }

  @override
  Future<void> updateStudent(StudentModel student) async {
    final students = await getAllStudents();
    final index = students.indexWhere((existing) => existing.id == student.id);
    if (index == -1) {
      throw StudentNotFoundException(student.id);
    }
    _ensureRegistrationNumberIsUnique(
      students.where((existing) => existing.id != student.id),
      student,
    );
    students[index] = student;
    await _saveStudents(students);
  }

  @override
  Future<void> deleteStudent(String id) async {
    final students = await getAllStudents();
    final index = students.indexWhere((student) => student.id == id);
    if (index == -1) {
      throw StudentNotFoundException(id);
    }
    students.removeAt(index);
    await _saveStudents(students);
  }

  void _ensureRegistrationNumberIsUnique(
    Iterable<StudentModel> students,
    StudentModel candidate,
  ) {
    final registrationNumber = _normalizeRegistrationNumber(
      candidate.registrationNumber,
    );
    if (students.any(
      (student) =>
          _normalizeRegistrationNumber(student.registrationNumber) ==
          registrationNumber,
    )) {
      throw DuplicateRegistrationNumberException(candidate.registrationNumber);
    }
  }

  String _normalizeRegistrationNumber(String value) =>
      value.trim().toLowerCase();

  Future<void> _saveStudents(List<StudentModel> students) async {
    await _ensureInitialized();
    await _storage.write(
      storageKey,
      students.map((student) => student.toJson()).toList(),
    );
  }
}

class DuplicateRegistrationNumberException implements Exception {
  const DuplicateRegistrationNumberException(this.registrationNumber);

  final String registrationNumber;

  @override
  String toString() =>
      'Registration number "$registrationNumber" is already in use.';
}

class DuplicateStudentIdException implements Exception {
  const DuplicateStudentIdException(this.id);

  final String id;

  @override
  String toString() => 'Student ID "$id" is already in use.';
}

class StudentNotFoundException implements Exception {
  const StudentNotFoundException(this.id);

  final String id;

  @override
  String toString() => 'Student with ID "$id" was not found.';
}
