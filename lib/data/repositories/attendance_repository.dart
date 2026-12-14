import 'dart:developer' as developer;

import 'package:student_management_system/data/models/attendance_model.dart';
import 'package:student_management_system/data/providers/attendance_provider.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

class AttendanceRepository {
  const AttendanceRepository({
    required this._attendanceProvider,
    required this._studentRepository,
  });

  final AttendanceDataSource _attendanceProvider;
  final StudentRepository _studentRepository;

  Future<AttendanceResult<List<AttendanceModel>>> getAttendanceByDate(
    DateTime date,
  ) {
    if (!_isValidDate(date)) {
      return Future<AttendanceResult<List<AttendanceModel>>>.value(
        const AttendanceResult<List<AttendanceModel>>.failure(
          'A valid attendance date is required.',
        ),
      );
    }
    final day = attendanceDateOnly(date);
    return _run<List<AttendanceModel>>(
      'Could not load attendance',
      () => _attendanceProvider.getAttendanceByDate(day),
    );
  }

  Future<AttendanceResult<List<AttendanceModel>>> getAllAttendance() {
    return _run<List<AttendanceModel>>(
      'Could not load attendance history',
      _attendanceProvider.getAllAttendance,
    );
  }

  Future<AttendanceResult<List<AttendanceModel>>> getStudentAttendanceHistory(
    String studentId,
  ) {
    final id = studentId.trim();
    if (id.isEmpty) {
      return Future<AttendanceResult<List<AttendanceModel>>>.value(
        const AttendanceResult<List<AttendanceModel>>.failure(
          'Student ID is required.',
        ),
      );
    }
    return _run<List<AttendanceModel>>(
      'Could not load student attendance history',
      () => _attendanceProvider.getStudentAttendanceHistory(id),
    );
  }

  Future<AttendanceResult<List<AttendanceModel>>> saveAttendance(
    List<AttendanceModel> records,
  ) async {
    if (records.isEmpty) {
      return const AttendanceResult<List<AttendanceModel>>.failure(
        'There are no attendance records to save.',
      );
    }
    final seenKeys = <String>{};
    for (final record in records) {
      final validationError = _validate(record);
      if (validationError != null) {
        return AttendanceResult<List<AttendanceModel>>.failure(validationError);
      }
      final key = _key(record.studentId, record.date);
      if (!seenKeys.add(key)) {
        return AttendanceResult<List<AttendanceModel>>.failure(
          'Attendance was provided more than once for student '
          '"${record.studentId}" on ${_dateKey(record.date)}.',
        );
      }
    }

    return _run<List<AttendanceModel>>('Could not save attendance', () async {
      final normalized = <AttendanceModel>[];
      final studentsResult = await _studentRepository.getAllStudents();
      if (!studentsResult.isSuccess) {
        throw StateError(
          studentsResult.error ?? 'Could not validate student records.',
        );
      }
      final students = studentsResult.data ?? const [];
      final studentsById = {
        for (final student in students) student.id: student,
      };
      for (final record in records) {
        final student = studentsById[record.studentId];
        if (student == null) {
          throw StateError(
            'Student "${record.studentId}" no longer exists. '
            'Refresh the student list and try again.',
          );
        }
        normalized.add(
          record.copyWith(
            studentName: student.fullName,
            registrationNumber: student.registrationNumber,
            date: attendanceDateOnly(record.date),
          ),
        );
      }
      await _attendanceProvider.saveAttendance(normalized);
      return normalized;
    });
  }

  Future<AttendanceResult<AttendanceModel>> updateAttendance(
    AttendanceModel record,
  ) async {
    final validationError = _validate(record);
    if (validationError != null) {
      return AttendanceResult<AttendanceModel>.failure(validationError);
    }
    return _run<AttendanceModel>('Could not update attendance', () async {
      final studentResult = await _studentRepository.getStudentById(
        record.studentId,
      );
      if (!studentResult.isSuccess || studentResult.data == null) {
        throw StateError(
          studentResult.error ?? 'The selected student no longer exists.',
        );
      }
      final student = studentResult.data!;
      final normalized = record.copyWith(
        studentName: student.fullName,
        registrationNumber: student.registrationNumber,
        date: attendanceDateOnly(record.date),
      );
      await _attendanceProvider.updateAttendance(normalized);
      return normalized;
    });
  }

  Future<AttendanceResult<AttendanceStatistics>> getAttendanceStatistics(
    DateTime date, {
    int? totalStudentCount,
  }) async {
    if (!_isValidDate(date)) {
      return const AttendanceResult<AttendanceStatistics>.failure(
        'A valid attendance date is required.',
      );
    }
    return _run<AttendanceStatistics>(
      'Could not calculate attendance statistics',
      () async {
        final records = await _attendanceProvider.getAttendanceByDate(date);
        final present = records
            .where((record) => record.status == AttendanceModel.present)
            .length;
        final absent = records
            .where((record) => record.status == AttendanceModel.absent)
            .length;
        final late = records
            .where((record) => record.status == AttendanceModel.late)
            .length;
        final total = totalStudentCount == null
            ? records.length
            : totalStudentCount > records.length
            ? totalStudentCount
            : records.length;
        return AttendanceStatistics(
          total: total,
          present: present,
          absent: absent + (total - records.length),
          late: late,
        );
      },
    );
  }

  Future<AttendanceResult<List<AttendanceStatistics>>>
  getAttendanceHistoryStatistics() {
    return _run<List<AttendanceStatistics>>(
      'Could not calculate attendance history',
      () async {
        final records = await _attendanceProvider.getAllAttendance();
        final byDate = <String, List<AttendanceModel>>{};
        for (final record in records) {
          byDate.putIfAbsent(_dateKey(record.date), () => <AttendanceModel>[]);
          byDate[_dateKey(record.date)]!.add(record);
        }
        final statistics = byDate.entries.map((entry) {
          final present = entry.value
              .where((record) => record.status == AttendanceModel.present)
              .length;
          final absent = entry.value
              .where((record) => record.status == AttendanceModel.absent)
              .length;
          final late = entry.value
              .where((record) => record.status == AttendanceModel.late)
              .length;
          return AttendanceStatistics(
            date: DateTime.parse(entry.key),
            total: entry.value.length,
            present: present,
            absent: absent,
            late: late,
          );
        }).toList();
        statistics.sort((a, b) => b.date!.compareTo(a.date!));
        return statistics;
      },
    );
  }

  String? _validate(AttendanceModel record) {
    if (record.studentId.trim().isEmpty) {
      return 'Student ID is required for attendance.';
    }
    if (record.studentName.trim().isEmpty ||
        record.registrationNumber.trim().isEmpty) {
      return 'Student information is incomplete. Refresh and try again.';
    }
    if (!_isValidDate(record.date)) {
      return 'A valid attendance date is required.';
    }
    if (!AttendanceModel.validStatuses.contains(record.status)) {
      return 'Select Present, Absent, or Late for attendance.';
    }
    return null;
  }

  Future<AttendanceResult<T>> _run<T>(
    String failurePrefix,
    Future<T> Function() operation,
  ) async {
    try {
      return AttendanceResult<T>.success(await operation());
    } on DuplicateAttendanceException catch (error) {
      return AttendanceResult<T>.failure(error.toString());
    } on AttendanceNotFoundException catch (error) {
      return AttendanceResult<T>.failure(error.toString());
    } on FormatException catch (error) {
      return AttendanceResult<T>.failure(
        'Stored attendance data is invalid: ${error.message}',
      );
    } catch (error, stackTrace) {
      developer.log(
        '$failurePrefix: $error',
        name: 'AttendanceRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return AttendanceResult<T>.failure('$failurePrefix: $error');
    }
  }
}

class AttendanceStatistics {
  const AttendanceStatistics({
    this.date,
    required this.total,
    required this.present,
    required this.absent,
    required this.late,
  });

  final DateTime? date;
  final int total;
  final int present;
  final int absent;
  final int late;

  double get percentage => total == 0 ? 0 : (present + late) * 100 / total;
}

class AttendanceResult<T> {
  const AttendanceResult.success(this.data) : error = null, isSuccess = true;

  const AttendanceResult.failure(this.error) : data = null, isSuccess = false;

  final T? data;
  final String? error;
  final bool isSuccess;
}

bool _isValidDate(DateTime value) =>
    value.year > 0 && value.month >= 1 && value.month <= 12 && value.day >= 1;

String _dateKey(DateTime date) {
  final day = attendanceDateOnly(date);
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

String _key(String studentId, DateTime date) => '$studentId|${_dateKey(date)}';
