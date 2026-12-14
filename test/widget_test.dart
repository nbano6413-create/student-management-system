// The app currently uses GetMaterialApp and Flutter's Material types.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/bindings/initial_binding.dart';
import 'package:student_management_system/app/routes/app_routes.dart';
import 'package:student_management_system/data/models/attendance_model.dart';
import 'package:student_management_system/data/models/student_model.dart';
import 'package:student_management_system/data/providers/attendance_provider.dart';
import 'package:student_management_system/data/providers/student_provider.dart';
import 'package:student_management_system/data/repositories/attendance_repository.dart';
import 'package:student_management_system/data/repositories/student_repository.dart';
import 'package:student_management_system/main.dart';

late _MemoryStudentDataSource _dataSource;
late _MemoryAttendanceDataSource _attendanceDataSource;

void main() {
  setUp(() {
    Get.reset();
    _dataSource = _MemoryStudentDataSource();
    _attendanceDataSource = _MemoryAttendanceDataSource();
    Get.put<StudentRepository>(StudentRepository(_dataSource));
    Get.put<AttendanceRepository>(
      AttendanceRepository(
        attendanceProvider: _attendanceDataSource,
        studentRepository: StudentRepository(_dataSource),
      ),
    );
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('GetX initializes the student management dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final app = tester.widget<GetMaterialApp>(find.byType(GetMaterialApp));

    expect(app.title, 'Student Management System');
    expect(app.initialRoute, AppRoutes.initial);
    expect(app.debugShowCheckedModeBanner, isFalse);
    expect(app.initialBinding, isA<InitialBinding>());
    expect(
      app.getPages?.map((page) => page.name),
      containsAll(<String>[
        AppRoutes.students,
        AppRoutes.addStudent,
        AppRoutes.editStudent,
        AppRoutes.studentDetails,
        AppRoutes.attendance,
        AppRoutes.attendanceHistory,
        AppRoutes.attendanceStudentHistory,
      ]),
    );
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Student Management System'), findsOneWidget);
    expect(
      find.textContaining('No attendance has been recorded today.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'student routes load details and preserve the route ID for edit',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('View students'));
      await tester.tap(find.text('View students'));
      await tester.pumpAndSettle();
      expect(find.text('Student directory'), findsOneWidget);
      expect(find.text('Alex Rivera'), findsOneWidget);

      await tester.tap(find.text('Alex Rivera'));
      await tester.pumpAndSettle();
      expect(find.text('Student details'), findsOneWidget);
      expect(find.text('alex.rivera@example.com'), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit student'), findsOneWidget);
      final nameField = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(nameField.controller?.text, 'Alex Rivera');

      await tester.enterText(find.byType(TextFormField).at(2), '555-0199');
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.studentDetails);
      expect(_dataSource.students.single.id, 'student-1');
      expect(_dataSource.students.single.createdAt, DateTime.utc(2026, 1, 1));
      expect(_dataSource.students.single.phone, '555-0199');

      final deleteButton = find.widgetWithText(FilledButton, 'Delete');
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(find.text('Delete student?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete').last);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.students);
      expect(_dataSource.students, isEmpty);
    },
  );

  testWidgets('student registration form rejects missing required fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View students'));
    await tester.tap(find.text('View students'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add student'));
    await tester.pumpAndSettle();

    expect(find.text('Register student'), findsOneWidget);
    await tester.ensureVisible(find.text('Register Student'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register Student'));
    await tester.pumpAndSettle();

    expect(find.text('Full name is required.'), findsOneWidget);
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Phone is required.'), findsOneWidget);
  });

  testWidgets(
    'adding a student persists through the repository and refreshes the list',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View students'));
      await tester.tap(find.text('View students'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add student'));
      await tester.pumpAndSettle();

      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.at(0), 'Taylor Kim');
      await tester.enterText(textFields.at(1), 'taylor.kim@example.com');
      await tester.enterText(textFields.at(2), '+1 (415) 555-0198');
      await tester.enterText(textFields.at(3), 'REG-200');

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Computer Science').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semester 5').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non-binary').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Register Student'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('Student directory'), findsOneWidget);
      expect(find.text('Taylor Kim'), findsOneWidget);
      expect(
        find.text('REG-200 · Computer Science · Semester 5'),
        findsOneWidget,
      );
    },
  );

  testWidgets('dashboard and attendance use saved attendance statistics', (
    WidgetTester tester,
  ) async {
    final day = attendanceDateOnly(DateTime.now());
    _attendanceDataSource.records.add(
      AttendanceModel(
        id: 'attendance-1',
        studentId: 'student-1',
        studentName: 'Alex Rivera',
        registrationNumber: 'REG-100',
        date: day,
        status: AttendanceModel.present,
        createdAt: DateTime.now(),
      ),
    );

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Present today'), findsOneWidget);
    expect(find.text('Overall attendance'), findsOneWidget);
    expect(find.text('100%'), findsWidgets);
    expect(find.text('Alex Rivera'), findsOneWidget);

    await tester.ensureVisible(find.text('Alex Rivera'));
    await tester.tap(find.text('Alex Rivera'));
    await tester.pumpAndSettle();
    expect(find.text('Student details'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Manage attendance').last);
    await tester.tap(find.text('Manage attendance').last);
    await tester.pumpAndSettle();
    expect(find.text('Attendance'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Alex Rivera'), findsOneWidget);
    expect(find.text('Present'), findsWidgets);
    expect(find.text('100%'), findsWidgets);
  });

  testWidgets(
    'dashboard shows only the five most recently registered students',
    (WidgetTester tester) async {
      final original = _dataSource.students.single;
      for (var index = 1; index <= 6; index++) {
        _dataSource.students.add(
          original.copyWith(
            id: 'student-$index',
            fullName: 'Recent Student $index',
            registrationNumber: 'REG-$index',
            createdAt: DateTime.utc(2026, 1, index + 1),
          ),
        );
      }

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.text('Recent Student 6'), findsOneWidget);
      expect(find.text('Recent Student 2'), findsOneWidget);
      expect(find.text('Recent Student 1'), findsNothing);
      expect(find.text('Alex Rivera'), findsNothing);
    },
  );

  testWidgets('attendance saves unique daily records and updates history', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage attendance'));
    await tester.tap(find.text('Manage attendance'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mark all present'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save attendance'));
    await tester.pumpAndSettle();
    expect(find.text('Save attendance?'), findsOneWidget);
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(_attendanceDataSource.records, hasLength(1));
    expect(
      _attendanceDataSource.records.single.status,
      AttendanceModel.present,
    );

    await tester.tap(find.byTooltip('Attendance history'));
    await tester.pumpAndSettle();
    expect(find.text('Previous attendance'), findsOneWidget);
    await tester.tap(
      find.textContaining('${DateTime.now().day}, ${DateTime.now().year}'),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Alex Rivera'), findsOneWidget);
    await tester.tap(find.text('Alex Rivera'));
    await tester.pumpAndSettle();
    expect(find.text('Student history'), findsOneWidget);

    await tester.tap(find.text('Present').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Late').last);
    await tester.pumpAndSettle();
    expect(find.text('Update attendance?'), findsOneWidget);
    await tester.tap(find.text('Update').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(_attendanceDataSource.records.single.status, AttendanceModel.late);
    expect(_attendanceDataSource.records, hasLength(1));
  });
}

class _MemoryStudentDataSource implements StudentDataSource {
  final List<StudentModel> students = <StudentModel>[
    StudentModel(
      id: 'student-1',
      fullName: 'Alex Rivera',
      email: 'alex.rivera@example.com',
      phone: '5550100',
      registrationNumber: 'REG-100',
      department: 'Engineering',
      semester: 3,
      gender: 'Prefer not to say',
      createdAt: DateTime.utc(2026, 1, 1),
    ),
  ];

  @override
  Future<List<StudentModel>> getAllStudents() async =>
      List<StudentModel>.of(students);

  @override
  Future<StudentModel?> getStudentById(String id) async {
    for (final student in students) {
      if (id == student.id) {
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
