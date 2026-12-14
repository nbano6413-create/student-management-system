class StudentModel {
  const StudentModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.registrationNumber,
    required this.department,
    required this.semester,
    required this.gender,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String registrationNumber;
  final String department;
  final int semester;
  final String gender;
  final DateTime createdAt;

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    String readString(String key) {
      final value = json[key];
      if (value is String) {
        return value;
      }
      throw FormatException('Student field "$key" must be a string.');
    }

    final semester = json['semester'];
    if (semester is! int) {
      throw const FormatException(
        'Student field "semester" must be an integer.',
      );
    }

    final createdAtValue = json['createdAt'];
    if (createdAtValue is! String) {
      throw const FormatException(
        'Student field "createdAt" must be a date string.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'Student field "createdAt" is not a valid date.',
      );
    }

    return StudentModel(
      id: readString('id'),
      fullName: readString('fullName'),
      email: readString('email'),
      phone: readString('phone'),
      registrationNumber: readString('registrationNumber'),
      department: readString('department'),
      semester: semester,
      gender: readString('gender'),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'registrationNumber': registrationNumber,
    'department': department,
    'semester': semester,
    'gender': gender,
    'createdAt': createdAt.toIso8601String(),
  };

  StudentModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? registrationNumber,
    String? department,
    int? semester,
    String? gender,
    DateTime? createdAt,
  }) {
    return StudentModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      gender: gender ?? this.gender,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
