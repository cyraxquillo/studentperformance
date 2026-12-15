import '../../auth/domain/portal_user.dart';

enum AttendanceStatus { present, absent, late, excused }

enum StudentEventType { classSession, exam, deadline }

enum StudentGoalMetric { termAverage, attendance }

DateTime modelDateTime(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.parse(value);
  throw FormatException('Expected a date/time value, got $value.');
}

class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.name,
    required this.section,
    required this.academicYear,
    this.teacherIds = const [],
    this.subjectIds = const [],
    this.studentIds = const [],
  });

  final String id;
  final String name;
  final String section;
  final String academicYear;
  final List<String> teacherIds;
  final List<String> subjectIds;
  final List<String> studentIds;

  factory SchoolClass.fromMap(String id, Map<String, Object?> data) =>
      SchoolClass(
        id: id,
        name: data['name'] as String? ?? '',
        section: data['section'] as String? ?? '',
        academicYear: data['academicYear'] as String? ?? '',
        teacherIds: List<String>.from(data['teacherIds'] as List? ?? const []),
        subjectIds: List<String>.from(data['subjectIds'] as List? ?? const []),
        studentIds: List<String>.from(data['studentIds'] as List? ?? const []),
      );

  Map<String, Object?> toMap() => {
    'name': name,
    'section': section,
    'academicYear': academicYear,
    'teacherIds': teacherIds,
    'subjectIds': subjectIds,
    'studentIds': studentIds,
  };

  SchoolClass copyWith({
    String? id,
    String? name,
    String? section,
    String? academicYear,
    List<String>? teacherIds,
    List<String>? subjectIds,
    List<String>? studentIds,
  }) => SchoolClass(
    id: id ?? this.id,
    name: name ?? this.name,
    section: section ?? this.section,
    academicYear: academicYear ?? this.academicYear,
    teacherIds: teacherIds ?? this.teacherIds,
    subjectIds: subjectIds ?? this.subjectIds,
    studentIds: studentIds ?? this.studentIds,
  );
}

class Subject {
  const Subject({required this.id, required this.name, required this.code});

  final String id;
  final String name;
  final String code;

  factory Subject.fromMap(String id, Map<String, Object?> data) => Subject(
    id: id,
    name: data['name'] as String? ?? '',
    code: data['code'] as String? ?? '',
  );

  Map<String, Object?> toMap() => {'name': name, 'code': code};
}

class TeachingAssignment {
  const TeachingAssignment({
    required this.id,
    required this.teacherId,
    required this.classId,
    required this.subjectId,
  });

  final String id;
  final String teacherId;
  final String classId;
  final String subjectId;

  factory TeachingAssignment.fromMap(String id, Map<String, Object?> data) =>
      TeachingAssignment(
        id: id,
        teacherId: data['teacherId'] as String? ?? '',
        classId: data['classId'] as String? ?? '',
        subjectId: data['subjectId'] as String? ?? '',
      );

  Map<String, Object?> toMap() => {
    'teacherId': teacherId,
    'classId': classId,
    'subjectId': subjectId,
  };
}

class Term {
  const Term({
    required this.id,
    required this.name,
    required this.startsAt,
    required this.endsAt,
  });

  final String id;
  final String name;
  final DateTime startsAt;
  final DateTime endsAt;

  factory Term.fromMap(String id, Map<String, Object?> data) => Term(
    id: id,
    name: data['name'] as String? ?? '',
    startsAt: modelDateTime(data['startsAt']),
    endsAt: modelDateTime(data['endsAt']),
  );

  Map<String, Object?> toMap() => {
    'name': name,
    'startsAt': startsAt,
    'endsAt': endsAt,
  };
}

class Enrollment {
  const Enrollment({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.termId,
    required this.enrolledAt,
  });

  final String id;
  final String studentId;
  final String classId;
  final String termId;
  final DateTime enrolledAt;

  factory Enrollment.fromMap(String id, Map<String, Object?> data) =>
      Enrollment(
        id: id,
        studentId: data['studentId'] as String? ?? '',
        classId: data['classId'] as String? ?? '',
        termId: data['termId'] as String? ?? '',
        enrolledAt: modelDateTime(data['enrolledAt']),
      );

  Map<String, Object?> toMap() => {
    'studentId': studentId,
    'classId': classId,
    'termId': termId,
    'enrolledAt': enrolledAt,
  };
}

class Grade {
  const Grade({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.subjectId,
    required this.termId,
    required this.assessmentType,
    required this.score,
    required this.maxScore,
    required this.weight,
    required this.recordedAt,
  });

  final String id;
  final String studentId;
  final String classId;
  final String subjectId;
  final String termId;
  final String assessmentType;
  final double score;
  final double maxScore;
  final double weight;
  final DateTime recordedAt;

  factory Grade.fromMap(String id, Map<String, Object?> data) => Grade(
    id: id,
    studentId: data['studentId'] as String? ?? '',
    classId: data['classId'] as String? ?? '',
    subjectId: data['subjectId'] as String? ?? '',
    termId: data['termId'] as String? ?? '',
    assessmentType: data['assessmentType'] as String? ?? '',
    score: (data['score'] as num? ?? 0).toDouble(),
    maxScore: (data['maxScore'] as num? ?? 100).toDouble(),
    weight: (data['weight'] as num? ?? 1).toDouble(),
    recordedAt: modelDateTime(data['recordedAt']),
  );

  Map<String, Object?> toMap() => {
    'studentId': studentId,
    'classId': classId,
    'subjectId': subjectId,
    'termId': termId,
    'assessmentType': assessmentType,
    'score': score,
    'maxScore': maxScore,
    'weight': weight,
    'recordedAt': recordedAt,
  };
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.date,
    required this.status,
  });

  final String id;
  final String studentId;
  final String classId;
  final DateTime date;
  final AttendanceStatus status;

  factory AttendanceRecord.fromMap(String id, Map<String, Object?> data) =>
      AttendanceRecord(
        id: id,
        studentId: data['studentId'] as String? ?? '',
        classId: data['classId'] as String? ?? '',
        date: modelDateTime(data['date']),
        status: AttendanceStatus.values.firstWhere(
          (status) => status.name == data['status'],
          orElse: () => throw FormatException(
            'Unknown attendance status: ${data['status']}',
          ),
        ),
      );

  Map<String, Object?> toMap() => {
    'studentId': studentId,
    'classId': classId,
    'date': date,
    'status': status.name,
  };
}

class Remark {
  const Remark({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.authorId,
    required this.content,
    required this.createdAt,
    this.type = 'academic',
  });

  final String id;
  final String studentId;
  final String classId;
  final String authorId;
  final String content;
  final DateTime createdAt;
  final String type;

  factory Remark.fromMap(String id, Map<String, Object?> data) => Remark(
    id: id,
    studentId: data['studentId'] as String? ?? '',
    classId: data['classId'] as String? ?? '',
    authorId: data['authorId'] as String? ?? '',
    content: data['content'] as String? ?? '',
    createdAt: modelDateTime(data['createdAt']),
    type: data['type'] as String? ?? 'academic',
  );

  Map<String, Object?> toMap() => {
    'studentId': studentId,
    'classId': classId,
    'authorId': authorId,
    'content': content,
    'createdAt': createdAt,
    'type': type,
  };
}

class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.authorId,
    required this.createdAt,
    this.roles = const [],
    this.classIds = const [],
  });

  final String id;
  final String title;
  final String body;
  final String authorId;
  final DateTime createdAt;
  final List<UserRole> roles;
  final List<String> classIds;

  factory Announcement.fromMap(String id, Map<String, Object?> data) =>
      Announcement(
        id: id,
        title: data['title'] as String? ?? '',
        body: data['body'] as String? ?? '',
        authorId: data['authorId'] as String? ?? '',
        createdAt: modelDateTime(data['createdAt']),
        roles: (data['roles'] as List? ?? const [])
            .map(UserRole.fromValue)
            .toList(),
        classIds: List<String>.from(data['classIds'] as List? ?? const []),
      );

  Map<String, Object?> toMap() => {
    'title': title,
    'body': body,
    'authorId': authorId,
    'createdAt': createdAt,
    'roles': roles.map((role) => role.routeSegment).toList(),
    'classIds': classIds,
  };
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final DateTime createdAt;
  final bool isRead;

  factory AppNotification.fromMap(String id, Map<String, Object?> data) =>
      AppNotification(
        id: id,
        userId: data['userId'] as String? ?? '',
        title: data['title'] as String? ?? '',
        body: data['body'] as String? ?? '',
        type: data['type'] as String? ?? 'general',
        createdAt: modelDateTime(data['createdAt']),
        isRead: data['isRead'] as bool? ?? false,
      );

  AppNotification copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    String? type,
    DateTime? createdAt,
    bool? isRead,
  }) => AppNotification(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    title: title ?? this.title,
    body: body ?? this.body,
    type: type ?? this.type,
    createdAt: createdAt ?? this.createdAt,
    isRead: isRead ?? this.isRead,
  );

  Map<String, Object?> toMap() => {
    'userId': userId,
    'title': title,
    'body': body,
    'type': type,
    'createdAt': createdAt,
    'isRead': isRead,
  };
}

class StudentEvent {
  const StudentEvent({
    required this.id,
    required this.studentId,
    required this.classId,
    required this.subjectId,
    required this.title,
    required this.startsAt,
    required this.type,
    this.endsAt,
    this.location = '',
  });

  final String id;
  final String studentId;
  final String classId;
  final String subjectId;
  final String title;
  final DateTime startsAt;
  final DateTime? endsAt;
  final StudentEventType type;
  final String location;

  factory StudentEvent.fromMap(String id, Map<String, Object?> data) =>
      StudentEvent(
        id: id,
        studentId: data['studentId'] as String? ?? '',
        classId: data['classId'] as String? ?? '',
        subjectId: data['subjectId'] as String? ?? '',
        title: data['title'] as String? ?? '',
        startsAt: modelDateTime(data['startsAt']),
        endsAt: data['endsAt'] == null ? null : modelDateTime(data['endsAt']),
        type: StudentEventType.values.firstWhere(
          (type) => type.name == data['type'],
          orElse: () => throw FormatException(
            'Unknown student event type: ${data['type']}',
          ),
        ),
        location: data['location'] as String? ?? '',
      );

  Map<String, Object?> toMap() => {
    'studentId': studentId,
    'classId': classId,
    'subjectId': subjectId,
    'title': title,
    'startsAt': startsAt,
    'endsAt': endsAt,
    'type': type.name,
    'location': location,
  };
}

class StudentGoal {
  const StudentGoal({
    required this.id,
    required this.studentId,
    required this.title,
    required this.metric,
    required this.target,
    required this.createdAt,
  });

  final String id;
  final String studentId;
  final String title;
  final StudentGoalMetric metric;
  final double target;
  final DateTime createdAt;

  factory StudentGoal.fromMap(String id, Map<String, Object?> data) =>
      StudentGoal(
        id: id,
        studentId: data['studentId'] as String? ?? '',
        title: data['title'] as String? ?? '',
        metric: StudentGoalMetric.values.firstWhere(
          (metric) => metric.name == data['metric'],
          orElse: () => throw FormatException(
            'Unknown student goal metric: ${data['metric']}',
          ),
        ),
        target: (data['target'] as num? ?? 0).toDouble(),
        createdAt: modelDateTime(data['createdAt']),
      );

  Map<String, Object?> toMap() => {
    'studentId': studentId,
    'title': title,
    'metric': metric.name,
    'target': target,
    'createdAt': createdAt,
  };
}
