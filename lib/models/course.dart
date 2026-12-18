class Course {
  final String code;
  final String name;
  final String department;
  final String instructor;
  final String level;

  const Course({
    required this.code,
    required this.name,
    required this.department,
    required this.instructor,
    this.level = '',
  });

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      code: (map['code'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      department: (map['department'] ?? '').toString(),
      instructor: (map['instructor'] ?? '').toString(),
      level: (map['level'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'department': department,
      'instructor': instructor,
      'level': level,
    };
  }
}
String normalizeLevel(String value) {
  final match = RegExp(r'\d').firstMatch(value);
  return match?.group(0) ?? '';
}