import 'dart:developer' as developer;

import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/providers/student_provider.dart';

class StudentRepository {
  const StudentRepository(this._provider);

  final StudentDataSource _provider;

  Future<StudentResult<List<StudentModel>>> getAllStudents() {
    return _run<List<StudentModel>>(
      'Could not load students',
      _provider.getAllStudents,
    );
  }

  Future<StudentResult<StudentModel>> getStudentById(String id) async {
    final normalizedId = id.trim();
    if (normalizedId.isEmpty) {
      return const StudentResult<StudentModel>.failure(
        'Student ID is required.',
      );
    }

    return _run<StudentModel>('Could not retrieve student', () async {
      final student = await _provider.getStudentById(normalizedId);
      if (student == null) {
        throw StudentNotFoundException(normalizedId);
      }
      return student;
    });
  }

  Future<StudentResult<StudentModel>> addStudent(StudentModel student) async {
    final normalizedStudent = _normalize(student);
    final validationError = _validate(normalizedStudent);
    if (validationError != null) {
      return StudentResult<StudentModel>.failure(validationError);
    }

    return _run<StudentModel>('Could not add student', () async {
      await _ensureUniqueRegistrationNumber(normalizedStudent);
      await _provider.addStudent(normalizedStudent);
      return normalizedStudent;
    });
  }

  Future<StudentResult<StudentModel>> updateStudent(
    StudentModel student,
  ) async {
    final normalizedStudent = _normalize(student);
    final validationError = _validate(normalizedStudent);
    if (validationError != null) {
      return StudentResult<StudentModel>.failure(validationError);
    }

    return _run<StudentModel>('Could not update student', () async {
      await _ensureUniqueRegistrationNumber(
        normalizedStudent,
        excludingId: normalizedStudent.id,
      );
      await _provider.updateStudent(normalizedStudent);
      return normalizedStudent;
    });
  }

  Future<StudentResult<bool>> deleteStudent(String id) async {
    final normalizedId = id.trim();
    if (normalizedId.isEmpty) {
      return const StudentResult<bool>.failure('Student ID is required.');
    }

    return _run<bool>('Could not delete student', () async {
      await _provider.deleteStudent(normalizedId);
      return true;
    });
  }

  StudentModel _normalize(StudentModel student) => student.copyWith(
    id: student.id.trim(),
    fullName: student.fullName.trim(),
    email: student.email.trim(),
    phone: student.phone.trim(),
    registrationNumber: student.registrationNumber.trim(),
    department: student.department.trim(),
    gender: student.gender.trim(),
  );

  String? _validate(StudentModel student) {
    final requiredFields = <String, String>{
      'Student ID': student.id,
      'Full name': student.fullName,
      'Email': student.email,
      'Phone': student.phone,
      'Registration number': student.registrationNumber,
      'Department': student.department,
      'Gender': student.gender,
    };
    for (final entry in requiredFields.entries) {
      if (entry.value.isEmpty) {
        return '${entry.key} is required.';
      }
    }
    if (!_emailPattern.hasMatch(student.email)) {
      return 'Enter a valid email address.';
    }
    if (student.semester < 1) {
      return 'Semester must be greater than zero.';
    }
    return null;
  }

  Future<void> _ensureUniqueRegistrationNumber(
    StudentModel student, {
    String? excludingId,
  }) async {
    final registrationNumber = _normalizeRegistrationNumber(
      student.registrationNumber,
    );
    final students = await _provider.getAllStudents();
    if (students.any(
      (existing) =>
          existing.id != excludingId &&
          _normalizeRegistrationNumber(existing.registrationNumber) ==
              registrationNumber,
    )) {
      throw DuplicateRegistrationNumberException(student.registrationNumber);
    }
  }

  String _normalizeRegistrationNumber(String value) =>
      value.trim().toLowerCase();

  Future<StudentResult<T>> _run<T>(
    String failurePrefix,
    Future<T> Function() operation,
  ) async {
    try {
      return StudentResult<T>.success(await operation());
    } on DuplicateRegistrationNumberException catch (error) {
      return StudentResult<T>.failure(error.toString());
    } on DuplicateStudentIdException catch (error) {
      return StudentResult<T>.failure(error.toString());
    } on StudentNotFoundException catch (error) {
      return StudentResult<T>.failure(error.toString());
    } on FormatException catch (error) {
      return StudentResult<T>.failure(
        'Stored student data is invalid: ${error.message}',
      );
    } catch (error, stackTrace) {
      developer.log(
        '$failurePrefix: $error',
        name: 'StudentRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return StudentResult<T>.failure('$failurePrefix: $error');
    }
  }
}

class StudentResult<T> {
  const StudentResult.success(this.data) : error = null, isSuccess = true;

  const StudentResult.failure(this.error) : data = null, isSuccess = false;

  final T? data;
  final String? error;
  final bool isSuccess;
}

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
