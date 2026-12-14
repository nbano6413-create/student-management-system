import 'package:flutter_test/flutter_test.dart';
import 'package:student_management_system/app/modules/attendance/controllers/attendance_controller.dart';
import 'package:student_management_system/data/models/attendance_model.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/providers/attendance_provider.dart';
import 'package:student_management_system/data/providers/student_provider.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';

void main() {
  late _MemoryAttendanceDataSource attendanceSource;
  late _MemoryStudentDataSource studentSource;
  late AttendanceRepository attendanceRepository;
  late StudentRepository studentRepository;

  setUp(() {
    attendanceSource = _MemoryAttendanceDataSource();
    studentSource = _MemoryStudentDataSource();
    studentRepository = StudentRepository(studentSource);
    attendanceRepository = AttendanceRepository(
      attendanceProvider: attendanceSource,
      studentRepository: studentRepository,
    );
  });

  test(
    'saves one record per student and date, and updates previous records',
    () async {
      final date = DateTime(2026, 8, 21);
      final first = _attendance(
        student: studentSource.student,
        date: date,
        status: AttendanceModel.present,
      );
      final saved = await attendanceRepository.saveAttendance(<AttendanceModel>[
        first,
      ]);

      expect(saved.isSuccess, isTrue);
      expect(attendanceSource.records, hasLength(1));

      final updated = await attendanceRepository.saveAttendance(
        <AttendanceModel>[first.copyWith(status: AttendanceModel.late)],
      );
      expect(updated.isSuccess, isTrue);
      expect(attendanceSource.records, hasLength(1));
      expect(attendanceSource.records.single.status, AttendanceModel.late);

      final stats = await attendanceRepository.getAttendanceStatistics(date);
      expect(stats.data?.total, 1);
      expect(stats.data?.late, 1);
      expect(stats.data?.percentage, 100);
    },
  );

  test('rejects attendance for a student no longer in the directory', () async {
    final result = await attendanceRepository.saveAttendance(<AttendanceModel>[
      _attendance(
        student: studentSource.student,
        studentId: 'missing-student',
        date: DateTime(2026, 8, 21),
        status: AttendanceModel.present,
      ),
    ]);

    expect(result.isSuccess, isFalse);
    expect(result.error, contains('no longer exists'));
    expect(attendanceSource.records, isEmpty);
  });

  test('controller marks all present and saves a selected date', () async {
    final controller = AttendanceController(
      attendanceRepository: attendanceRepository,
      studentRepository: studentRepository,
    );
    final date = DateTime(2026, 9, 3);
    await controller.selectDate(date);
    expect(controller.statistics.value.absent, 1);

    controller.markAllPresent();
    expect(controller.statistics.value.present, 1);
    final saved = await controller.saveAttendance();

    expect(saved.isSuccess, isTrue);
    expect(attendanceSource.records.single.status, AttendanceModel.present);
    expect(attendanceSource.records.single.date, attendanceDateOnly(date));
    controller.onClose();
  });
}

AttendanceModel _attendance({
  required StudentModel student,
  String? studentId,
  required DateTime date,
  required String status,
}) {
  return AttendanceModel(
    id: 'attendance-${studentId ?? student.id}',
    studentId: studentId ?? student.id,
    studentName: student.fullName,
    registrationNumber: student.registrationNumber,
    date: date,
    status: status,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

class _MemoryStudentDataSource implements StudentDataSource {
  final StudentModel student = StudentModel(
    id: 'student-1',
    fullName: 'Alex Rivera',
    email: 'alex.rivera@example.com',
    phone: '5550100',
    registrationNumber: 'REG-100',
    department: 'Engineering',
    semester: 3,
    gender: 'Prefer not to say',
    createdAt: DateTime.utc(2026, 1, 1),
  );

  @override
  Future<List<StudentModel>> getAllStudents() async => <StudentModel>[student];

  @override
  Future<StudentModel?> getStudentById(String id) async =>
      id == student.id ? student : null;

  @override
  Future<void> addStudent(StudentModel student) async {}

  @override
  Future<void> updateStudent(StudentModel student) async {}

  @override
  Future<void> deleteStudent(String id) async {}
}

class _MemoryAttendanceDataSource implements AttendanceDataSource {
  final List<AttendanceModel> records = <AttendanceModel>[];

  @override
  Future<List<AttendanceModel>> getAllAttendance() async =>
      List<AttendanceModel>.of(records);

  @override
  Future<List<AttendanceModel>> getAttendanceByDate(DateTime date) async =>
      records
          .where(
            (record) =>
                attendanceDateOnly(record.date) == attendanceDateOnly(date),
          )
          .toList(growable: false);

  @override
  Future<void> saveAttendance(List<AttendanceModel> incoming) async {
    for (final record in incoming) {
      final index = records.indexWhere(
        (existing) =>
            existing.studentId == record.studentId &&
            attendanceDateOnly(existing.date) ==
                attendanceDateOnly(record.date),
      );
      if (index == -1) {
        records.add(record);
      } else {
        records[index] = record.copyWith(
          id: records[index].id,
          createdAt: records[index].createdAt,
        );
      }
    }
  }

  @override
  Future<void> updateAttendance(AttendanceModel record) async {
    final index = records.indexWhere((existing) => existing.id == record.id);
    if (index >= 0) {
      records[index] = record;
    }
  }

  @override
  Future<List<AttendanceModel>> getStudentAttendanceHistory(
    String studentId,
  ) async => records.where((record) => record.studentId == studentId).toList();
}
