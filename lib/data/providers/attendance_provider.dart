import 'package:get_storage/get_storage.dart';
import 'package:student_management_system/data/models/attendance_model.dart';

abstract interface class AttendanceDataSource {
  Future<List<AttendanceModel>> getAllAttendance();

  Future<List<AttendanceModel>> getAttendanceByDate(DateTime date);

  Future<void> saveAttendance(List<AttendanceModel> records);

  Future<void> updateAttendance(AttendanceModel record);

  Future<List<AttendanceModel>> getStudentAttendanceHistory(String studentId);
}

class AttendanceProvider implements AttendanceDataSource {
  AttendanceProvider({GetStorage? storage})
    : _storage = storage ?? GetStorage();

  static const String storageKey = 'attendance_records';

  final GetStorage _storage;
  Future<void>? _initialization;

  Future<void> _ensureInitialized() {
    return _initialization ??= _storage.initStorage.then<void>((_) {});
  }

  @override
  Future<List<AttendanceModel>> getAllAttendance() async {
    await _ensureInitialized();
    final Object? storedRecords = _storage.read<Object?>(storageKey);
    if (storedRecords == null) {
      return <AttendanceModel>[];
    }
    if (storedRecords is! List) {
      throw const FormatException('Stored attendance data must be a list.');
    }

    final records = <AttendanceModel>[];
    final uniqueKeys = <String>{};
    for (var index = 0; index < storedRecords.length; index++) {
      final Object? rawRecord = storedRecords[index];
      if (rawRecord is! Map) {
        throw FormatException(
          'Stored attendance at index $index must be an object.',
        );
      }
      final json = <String, dynamic>{};
      rawRecord.forEach((Object? key, Object? value) {
        if (key is! String) {
          throw FormatException(
            'Stored attendance at index $index has an invalid field name.',
          );
        }
        json[key] = value;
      });

      try {
        final record = AttendanceModel.fromJson(json);
        final key = _uniqueKey(record.studentId, record.date);
        if (!uniqueKeys.add(key)) {
          throw FormatException(
            'Duplicate attendance for student "${record.studentId}" on '
            '${_dateKey(record.date)}.',
          );
        }
        records.add(record);
      } on FormatException catch (error) {
        throw FormatException(
          'Stored attendance at index $index is invalid: ${error.message}',
        );
      }
    }
    return records;
  }

  @override
  Future<List<AttendanceModel>> getAttendanceByDate(DateTime date) async {
    final key = _dateKey(date);
    final records = await getAllAttendance();
    return records
        .where((record) => _dateKey(record.date) == key)
        .toList(growable: false);
  }

  @override
  Future<void> saveAttendance(List<AttendanceModel> records) async {
    if (records.isEmpty) {
      return;
    }
    final incomingKeys = <String>{};
    for (final record in records) {
      if (!AttendanceModel.validStatuses.contains(record.status)) {
        throw FormatException(
          'Attendance status "${record.status}" is invalid.',
        );
      }
      if (!incomingKeys.add(_uniqueKey(record.studentId, record.date))) {
        throw DuplicateAttendanceException(
          record.studentId,
          _dateKey(record.date),
        );
      }
    }

    final existing = await getAllAttendance();
    final updatedByKey = <String, AttendanceModel>{
      for (final record in existing)
        _uniqueKey(record.studentId, record.date): record,
    };
    for (final record in records) {
      final key = _uniqueKey(record.studentId, record.date);
      final previous = updatedByKey[key];
      updatedByKey[key] = record.copyWith(
        id: previous?.id ?? record.id,
        createdAt: previous?.createdAt ?? record.createdAt,
      );
    }
    await _writeRecords(updatedByKey.values.toList(growable: false));
  }

  @override
  Future<void> updateAttendance(AttendanceModel record) async {
    if (!AttendanceModel.validStatuses.contains(record.status)) {
      throw FormatException('Attendance status "${record.status}" is invalid.');
    }
    final records = await getAllAttendance();
    final key = _uniqueKey(record.studentId, record.date);
    final index = records.indexWhere(
      (existing) => _uniqueKey(existing.studentId, existing.date) == key,
    );
    if (index == -1) {
      throw AttendanceNotFoundException(
        record.studentId,
        _dateKey(record.date),
      );
    }
    records[index] = record.copyWith(
      id: records[index].id,
      createdAt: records[index].createdAt,
    );
    await _writeRecords(records);
  }

  @override
  Future<List<AttendanceModel>> getStudentAttendanceHistory(
    String studentId,
  ) async {
    final id = studentId.trim();
    final records = await getAllAttendance();
    final history = records
        .where((record) => record.studentId == id)
        .toList(growable: false);
    history.sort((a, b) => b.date.compareTo(a.date));
    return history;
  }

  Future<void> _writeRecords(List<AttendanceModel> records) async {
    await _ensureInitialized();
    await _storage.write(
      storageKey,
      records.map((record) => record.toJson()).toList(growable: false),
    );
  }
}

String _dateKey(DateTime date) {
  final day = attendanceDateOnly(date);
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

String _uniqueKey(String studentId, DateTime date) =>
    '$studentId|${_dateKey(date)}';

class DuplicateAttendanceException implements Exception {
  const DuplicateAttendanceException(this.studentId, this.date);

  final String studentId;
  final String date;

  @override
  String toString() =>
      'Attendance for student "$studentId" on $date already exists.';
}

class AttendanceNotFoundException implements Exception {
  const AttendanceNotFoundException(this.studentId, this.date);

  final String studentId;
  final String date;

  @override
  String toString() =>
      'Attendance for student "$studentId" on $date was not found.';
}
