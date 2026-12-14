class AttendanceModel {
  const AttendanceModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.registrationNumber,
    required this.date,
    required this.status,
    required this.createdAt,
  });

  static const String present = 'Present';
  static const String absent = 'Absent';
  static const String late = 'Late';
  static const Set<String> validStatuses = <String>{present, absent, late};

  final String id;
  final String studentId;
  final String studentName;
  final String registrationNumber;
  final DateTime date;
  final String status;
  final DateTime createdAt;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    String readString(String key) {
      final value = json[key];
      if (value is String) {
        return value;
      }
      throw FormatException('Attendance field "$key" must be a string.');
    }

    DateTime readDate(String key) {
      final value = json[key];
      if (value is! String) {
        throw FormatException('Attendance field "$key" must be a date string.');
      }
      final parsed = DateTime.tryParse(value);
      if (parsed == null) {
        throw FormatException('Attendance field "$key" is not a valid date.');
      }
      return parsed;
    }

    final status = readString('status');
    if (!validStatuses.contains(status)) {
      throw FormatException('Attendance status "$status" is not supported.');
    }

    return AttendanceModel(
      id: readString('id'),
      studentId: readString('studentId'),
      studentName: readString('studentName'),
      registrationNumber: readString('registrationNumber'),
      date: _dateOnly(readDate('date')),
      status: status,
      createdAt: readDate('createdAt'),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'studentId': studentId,
    'studentName': studentName,
    'registrationNumber': registrationNumber,
    'date': _dateOnly(date).toIso8601String(),
    'status': status,
    'createdAt': createdAt.toIso8601String(),
  };

  AttendanceModel copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? registrationNumber,
    DateTime? date,
    String? status,
    DateTime? createdAt,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      date: _dateOnly(date ?? this.date),
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

DateTime attendanceDateOnly(DateTime value) => _dateOnly(value);

DateTime _dateOnly(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}
