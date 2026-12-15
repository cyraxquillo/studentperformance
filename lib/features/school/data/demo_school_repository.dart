import '../../auth/domain/portal_user.dart';
import '../../auth/data/demo_auth_repository.dart';
import '../domain/grade_calculator.dart';
import '../domain/school_models.dart';
import '../domain/school_repository.dart';

class DemoSchoolRepository implements SchoolRepository {
  static final _classes = [
    const SchoolClass(
      id: 'class-8a',
      name: 'Grade 8',
      section: 'A',
      academicYear: '2026–2027',
      teacherIds: ['user-maya'],
      subjectIds: ['math', 'science', 'english'],
      studentIds: ['user-alex', 'user-olivia'],
    ),
  ];

  static final _subjects = <Subject>[
    Subject(id: 'math', name: 'Mathematics', code: 'MATH-8'),
    Subject(id: 'science', name: 'Science', code: 'SCI-8'),
    Subject(id: 'english', name: 'English', code: 'ENG-8'),
  ];

  static final _assignments = [
    const TeachingAssignment(
      id: 'assignment-maya-math-8a',
      teacherId: 'user-maya',
      classId: 'class-8a',
      subjectId: 'math',
    ),
    const TeachingAssignment(
      id: 'assignment-maya-science-8a',
      teacherId: 'user-maya',
      classId: 'class-8a',
      subjectId: 'science',
    ),
  ];

  static final _terms = [
    Term(
      id: 'term-1',
      name: 'Term 1',
      startsAt: DateTime(2026, 8, 24),
      endsAt: DateTime(2026, 11, 1),
    ),
    Term(
      id: 'term-2',
      name: 'Term 2',
      startsAt: DateTime(2026, 11, 2),
      endsAt: DateTime(2026, 12, 18),
    ),
  ];

  static final _enrollments = [
    Enrollment(
      id: 'enrollment-alex',
      studentId: 'user-alex',
      classId: 'class-8a',
      termId: 'term-1',
      enrolledAt: DateTime(2026, 8, 24),
    ),
    Enrollment(
      id: 'enrollment-olivia',
      studentId: 'user-olivia',
      classId: 'class-8a',
      termId: 'term-1',
      enrolledAt: DateTime(2026, 8, 24),
    ),
  ];

  static final _grades = [
    Grade(
      id: 'grade-alex-math-1',
      studentId: 'user-alex',
      classId: 'class-8a',
      subjectId: 'math',
      termId: 'term-1',
      assessmentType: 'Quiz',
      score: 88,
      maxScore: 100,
      weight: 0.25,
      recordedAt: DateTime(2026, 10, 12),
    ),
    Grade(
      id: 'grade-alex-science-1',
      studentId: 'user-alex',
      classId: 'class-8a',
      subjectId: 'science',
      termId: 'term-2',
      assessmentType: 'Project',
      score: 93,
      maxScore: 100,
      weight: 0.4,
      recordedAt: DateTime(2026, 11, 3),
    ),
    Grade(
      id: 'grade-alex-science-term-1',
      studentId: 'user-alex',
      classId: 'class-8a',
      subjectId: 'science',
      termId: 'term-1',
      assessmentType: 'Quiz',
      score: 90.5,
      maxScore: 100,
      weight: 0.4,
      recordedAt: DateTime(2026, 10, 20),
    ),
    Grade(
      id: 'grade-alex-math-term-2',
      studentId: 'user-alex',
      classId: 'class-8a',
      subjectId: 'math',
      termId: 'term-2',
      assessmentType: 'Exam',
      score: 90.5,
      maxScore: 100,
      weight: 0.3,
      recordedAt: DateTime(2026, 12, 6),
    ),
    Grade(
      id: 'grade-olivia-math-1',
      studentId: 'user-olivia',
      classId: 'class-8a',
      subjectId: 'math',
      termId: 'term-1',
      assessmentType: 'Quiz',
      score: 91,
      maxScore: 100,
      weight: 0.25,
      recordedAt: DateTime(2026, 10, 12),
    ),
  ];

  static final _attendance = [
    AttendanceRecord(
      id: 'attendance-alex-1',
      studentId: 'user-alex',
      classId: 'class-8a',
      date: DateTime(2026, 12, 10),
      status: AttendanceStatus.present,
    ),
    AttendanceRecord(
      id: 'attendance-alex-2',
      studentId: 'user-alex',
      classId: 'class-8a',
      date: DateTime(2026, 12, 11),
      status: AttendanceStatus.present,
    ),
    AttendanceRecord(
      id: 'attendance-alex-3',
      studentId: 'user-alex',
      classId: 'class-8a',
      date: DateTime(2026, 12, 12),
      status: AttendanceStatus.late,
    ),
    AttendanceRecord(
      id: 'attendance-olivia-1',
      studentId: 'user-olivia',
      classId: 'class-8a',
      date: DateTime(2026, 12, 10),
      status: AttendanceStatus.present,
    ),
  ];

  static final _remarks = [
    Remark(
      id: 'remark-alex-1',
      studentId: 'user-alex',
      classId: 'class-8a',
      authorId: 'user-maya',
      content: 'Alex explains mathematical reasoning clearly in class.',
      createdAt: DateTime(2026, 12, 8),
    ),
    Remark(
      id: 'remark-olivia-1',
      studentId: 'user-olivia',
      classId: 'class-8a',
      authorId: 'user-maya',
      content: 'Olivia has shown great consistency with her assignments.',
      createdAt: DateTime(2026, 12, 9),
    ),
  ];

  static final _announcements = [
    Announcement(
      id: 'announcement-exams',
      title: 'Term assessments',
      body: 'Term assessments begin next week. Check your class schedule.',
      authorId: 'user-admin',
      createdAt: DateTime(2026, 12, 10),
      roles: UserRole.values,
      classIds: const ['class-8a'],
    ),
  ];

  static final _notifications = [
    AppNotification(
      id: 'notification-alex-grade',
      userId: 'user-alex',
      title: 'A new grade is available',
      body: 'Your Science project grade has been posted.',
      type: 'grade',
      createdAt: DateTime(2026, 12, 11),
    ),
  ];

  static final _studentEvents = _createStudentEvents();

  static final _studentGoals = <StudentGoal>[
    StudentGoal(
      id: 'goal-alex-average',
      studentId: 'user-alex',
      title: 'Reach a 92% term average',
      metric: StudentGoalMetric.termAverage,
      target: 92,
      createdAt: DateTime(2026, 12, 1),
    ),
    StudentGoal(
      id: 'goal-alex-attendance',
      studentId: 'user-alex',
      title: 'Keep attendance above 95%',
      metric: StudentGoalMetric.attendance,
      target: 95,
      createdAt: DateTime(2026, 12, 1),
    ),
    StudentGoal(
      id: 'goal-olivia-average',
      studentId: 'user-olivia',
      title: 'Reach a 93% term average',
      metric: StudentGoalMetric.termAverage,
      target: 93,
      createdAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<List<SchoolClass>> getClasses() async => List.unmodifiable(_classes);

  @override
  Future<List<AppUser>> getStudentsForClass(String classId) async {
    final schoolClass = _classes
        .where((item) => item.id == classId)
        .firstOrNull;
    if (schoolClass == null) {
      throw StateError('The selected class no longer exists.');
    }
    return DemoAuthRepository.users.values
        .where(
          (user) =>
              user.role == UserRole.student &&
              user.isActive &&
              schoolClass.studentIds.contains(user.id),
        )
        .toList(growable: false);
  }

  @override
  Future<List<AppUser>> getLinkedChildren({
    required List<String> childIds,
  }) async => DemoAuthRepository.users.values
      .where(
        (user) =>
            user.role == UserRole.student &&
            user.isActive &&
            childIds.contains(user.id),
      )
      .toList(growable: false);

  @override
  Future<List<TeachingAssignment>> getTeachingAssignments({
    String? teacherId,
  }) async => _assignments
      .where(
        (assignment) => teacherId == null || assignment.teacherId == teacherId,
      )
      .toList(growable: false);

  List<TeachingAssignment> get teachingAssignments =>
      List.unmodifiable(_assignments);

  void upsertClass(SchoolClass schoolClass) {
    final index = _classes.indexWhere((item) => item.id == schoolClass.id);
    if (index == -1) {
      _classes.add(schoolClass);
    } else {
      _classes[index] = schoolClass;
    }
  }

  void removeClass(String classId) {
    if (_grades.any((grade) => grade.classId == classId) ||
        _attendance.any((record) => record.classId == classId) ||
        _enrollments.any((enrollment) => enrollment.classId == classId)) {
      throw StateError(
        'This class has academic records or enrollments and cannot be deleted.',
      );
    }
    _classes.removeWhere((item) => item.id == classId);
    _assignments.removeWhere((item) => item.classId == classId);
  }

  void upsertSubject(Subject subject) {
    final index = _subjects.indexWhere((item) => item.id == subject.id);
    if (index == -1) {
      _subjects.add(subject);
    } else {
      _subjects[index] = subject;
    }
  }

  void removeSubject(String subjectId) {
    _subjects.removeWhere((item) => item.id == subjectId);
  }

  void upsertTerm(Term term) {
    final index = _terms.indexWhere((item) => item.id == term.id);
    if (index == -1) {
      _terms.add(term);
    } else {
      _terms[index] = term;
    }
  }

  void removeTerm(String termId) {
    _terms.removeWhere((item) => item.id == termId);
  }

  void assignTeachingAssignment(TeachingAssignment assignment) {
    final assignmentIndex = _assignments.indexWhere(
      (item) => item.id == assignment.id,
    );
    if (assignmentIndex == -1) {
      _assignments.add(assignment);
    } else {
      _assignments[assignmentIndex] = assignment;
    }
    final classIndex = _classes.indexWhere(
      (item) => item.id == assignment.classId,
    );
    if (classIndex == -1) {
      throw StateError('The selected class no longer exists.');
    }
    final schoolClass = _classes[classIndex];
    _classes[classIndex] = schoolClass.copyWith(
      teacherIds: {...schoolClass.teacherIds, assignment.teacherId}.toList(),
      subjectIds: {...schoolClass.subjectIds, assignment.subjectId}.toList(),
    );
  }

  void addAnnouncement(Announcement announcement) =>
      _announcements.insert(0, announcement);

  @override
  Future<List<Subject>> getSubjects() async => List.unmodifiable(_subjects);

  @override
  Future<List<Term>> getTerms() async => List.unmodifiable(_terms);

  @override
  Future<List<Enrollment>> getEnrollments({String? studentId}) async =>
      _filterStudent(_enrollments, studentId, (item) => item.studentId);

  @override
  Future<List<Grade>> getGrades({String? studentId}) async =>
      _filterStudent(_grades, studentId, (item) => item.studentId);

  @override
  Future<List<AttendanceRecord>> getAttendance({String? studentId}) async =>
      _filterStudent(_attendance, studentId, (item) => item.studentId);

  @override
  Future<List<Remark>> getRemarks({String? studentId}) async =>
      _filterStudent(_remarks, studentId, (item) => item.studentId);

  @override
  Future<List<StudentEvent>> getStudentEvents({String? studentId}) async =>
      _filterStudent(_studentEvents, studentId, (item) => item.studentId);

  @override
  Future<List<StudentGoal>> getStudentGoals({String? studentId}) async =>
      _filterStudent(_studentGoals, studentId, (item) => item.studentId);

  @override
  Future<void> saveStudentGoal(StudentGoal goal) async {
    final student = DemoAuthRepository.users.values
        .where(
          (user) =>
              user.id == goal.studentId &&
              user.role == UserRole.student &&
              user.isActive,
        )
        .firstOrNull;
    if (student == null ||
        goal.title.trim().isEmpty ||
        !goal.target.isFinite ||
        goal.target <= 0 ||
        goal.target > 100) {
      throw const FormatException(
        'Enter a goal title and a target between 1% and 100%.',
      );
    }
    final index = _studentGoals.indexWhere((item) => item.id == goal.id);
    if (index == -1) {
      _studentGoals.add(goal);
    } else {
      _studentGoals[index] = goal;
    }
  }

  @override
  Future<void> deleteStudentGoal(String goalId) async {
    _studentGoals.removeWhere((goal) => goal.id == goalId);
  }

  @override
  Future<void> saveGrade(Grade grade) async {
    GradeCalculator.validate(
      score: grade.score,
      maxScore: grade.maxScore,
      weight: grade.weight,
    );
    final index = _grades.indexWhere((item) => item.id == grade.id);
    if (index == -1) {
      _grades.add(grade);
    } else {
      _grades[index] = grade;
    }
  }

  @override
  Future<void> saveAttendanceRecords(List<AttendanceRecord> records) async {
    for (final record in records) {
      final index = _attendance.indexWhere((item) => item.id == record.id);
      if (index == -1) {
        _attendance.add(record);
      } else {
        _attendance[index] = record;
      }
    }
  }

  @override
  Future<void> saveRemark(Remark remark) async {
    final index = _remarks.indexWhere((item) => item.id == remark.id);
    if (index == -1) {
      _remarks.add(remark);
    } else {
      _remarks[index] = remark;
    }
  }

  @override
  Future<Announcement> postAnnouncement({
    required String title,
    required String body,
    required String authorId,
    required List<UserRole> roles,
    required List<String> classIds,
  }) async {
    if (title.trim().isEmpty || body.trim().isEmpty || roles.isEmpty) {
      throw const FormatException(
        'Enter a title and message, and choose at least one audience role.',
      );
    }
    final author = DemoAuthRepository.users.values
        .where((user) => user.id == authorId)
        .firstOrNull;
    if (author == null || !author.isActive) {
      throw const FormatException('The announcing account is not active.');
    }
    final targetClasses = _classes
        .where((schoolClass) => classIds.contains(schoolClass.id))
        .toList(growable: false);
    if (targetClasses.length != classIds.toSet().length ||
        (author.role == UserRole.teacher &&
            targetClasses.any(
              (schoolClass) => !schoolClass.teacherIds.contains(authorId),
            ))) {
      throw const FormatException(
        'Teachers can only announce to their assigned classes.',
      );
    }
    final announcement = Announcement(
      id: 'announcement-demo-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      body: body.trim(),
      authorId: authorId,
      createdAt: DateTime.now(),
      roles: List.unmodifiable(roles),
      classIds: List.unmodifiable(classIds),
    );
    _announcements.insert(0, announcement);
    return announcement;
  }

  @override
  Future<List<Announcement>> getAnnouncements({
    UserRole? role,
    String? classId,
  }) async => _announcements
      .where((item) => role == null || item.roles.contains(role))
      .where((item) => classId == null || item.classIds.contains(classId))
      .toList(growable: false);

  @override
  Future<List<AppNotification>> getNotifications({
    required String userId,
  }) async => _notifications
      .where((item) => item.userId == userId)
      .toList(growable: false);

  @override
  Future<bool> registerForPushNotifications({
    required String userId,
    required List<String> categories,
  }) async => true;

  @override
  Future<void> updatePushNotificationCategories({
    required String userId,
    required List<String> categories,
  }) async {}

  @override
  Future<void> savePushToken({
    required String userId,
    required String token,
    required List<String> categories,
  }) async {}

  @override
  Future<void> unregisterFromPushNotifications({
    required String userId,
  }) async {}

  @override
  Future<void> markNotificationRead({
    required String userId,
    required String notificationId,
  }) async {
    final index = _notifications.indexWhere(
      (item) => item.id == notificationId && item.userId == userId,
    );
    if (index == -1) {
      throw StateError('The selected notification does not exist.');
    }
    _notifications[index] = _notifications[index].copyWith(isRead: true);
  }

  List<T> _filterStudent<T>(
    List<T> source,
    String? studentId,
    String Function(T) readStudentId,
  ) => source
      .where((item) => studentId == null || readStudentId(item) == studentId)
      .toList(growable: false);

  static List<StudentEvent> _createStudentEvents() {
    final now = DateTime.now();
    final schedule = [
      (weekday: DateTime.monday, subjectId: 'math', title: 'Mathematics'),
      (weekday: DateTime.wednesday, subjectId: 'science', title: 'Science'),
      (weekday: DateTime.friday, subjectId: 'english', title: 'English'),
    ];
    final events = <StudentEvent>[];
    for (final schoolClass in _classes) {
      final classSchedule = schedule
          .where((lesson) => schoolClass.subjectIds.contains(lesson.subjectId))
          .toList(growable: false);
      for (final studentId in schoolClass.studentIds) {
        for (final lesson in classSchedule) {
          for (final weekOffset in [0, 7]) {
            var daysAhead = (lesson.weekday - now.weekday + 7) % 7;
            if (daysAhead == 0) daysAhead = 7;
            final startsAt = DateTime(
              now.year,
              now.month,
              now.day + daysAhead + weekOffset,
              9,
            );
            events.add(
              StudentEvent(
                id: 'schedule-${schoolClass.id}-$studentId-${lesson.subjectId}-$weekOffset',
                studentId: studentId,
                classId: schoolClass.id,
                subjectId: lesson.subjectId,
                title: lesson.title,
                startsAt: startsAt,
                endsAt: startsAt.add(const Duration(minutes: 50)),
                type: StudentEventType.classSession,
                location: 'Room ${schoolClass.name} ${schoolClass.section}',
              ),
            );
          }
        }

        if (schoolClass.subjectIds.contains('math')) {
          events.add(
            StudentEvent(
              id: 'exam-${schoolClass.id}-$studentId-math',
              studentId: studentId,
              classId: schoolClass.id,
              subjectId: 'math',
              title: 'Mathematics unit assessment',
              startsAt: DateTime(now.year, now.month, now.day + 5, 10),
              type: StudentEventType.exam,
              location: 'Room ${schoolClass.name} ${schoolClass.section}',
            ),
          );
        }
        if (schoolClass.subjectIds.contains('science')) {
          events.add(
            StudentEvent(
              id: 'deadline-${schoolClass.id}-$studentId-science',
              studentId: studentId,
              classId: schoolClass.id,
              subjectId: 'science',
              title: 'Science lab report due',
              startsAt: DateTime(now.year, now.month, now.day + 3, 23, 59),
              type: StudentEventType.deadline,
            ),
          );
        }
      }
    }
    return events;
  }
}
