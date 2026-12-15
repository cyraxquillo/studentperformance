import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';

final studentProgressProvider = FutureProvider<StudentProgress>((ref) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null || user.role != UserRole.student) {
    throw StateError('Student access is required.');
  }
  final repository = ref.watch(schoolRepositoryProvider);
  final classesFuture = repository.getClasses();
  final subjectsFuture = repository.getSubjects();
  final termsFuture = repository.getTerms();
  final gradesFuture = repository.getGrades(studentId: user.id);
  final attendanceFuture = repository.getAttendance(studentId: user.id);
  final remarksFuture = repository.getRemarks(studentId: user.id);
  final announcementsFuture = repository.getAnnouncements(
    role: UserRole.student,
  );
  final eventsFuture = repository.getStudentEvents(studentId: user.id);
  final goalsFuture = repository.getStudentGoals(studentId: user.id);

  final classes = await classesFuture;
  final subjects = await subjectsFuture;
  final terms = (await termsFuture).toList()
    ..sort((first, second) => first.startsAt.compareTo(second.startsAt));
  final grades = await gradesFuture;
  final attendance = await attendanceFuture;
  final remarks = await remarksFuture;
  final announcements = await announcementsFuture;
  final events = await eventsFuture;
  final goals = await goalsFuture;
  final classIds = classes.map((schoolClass) => schoolClass.id).toSet();

  return StudentProgress(
    studentId: user.id,
    classes: classes,
    subjects: subjects,
    terms: terms,
    grades: grades,
    attendance: attendance,
    remarks: remarks
        .where((remark) => classIds.contains(remark.classId))
        .toList(growable: false),
    announcements: announcements,
    events: events,
    goals: goals,
  );
});

class StudentProgress {
  const StudentProgress({
    required this.studentId,
    required this.classes,
    required this.subjects,
    required this.terms,
    required this.grades,
    required this.attendance,
    required this.remarks,
    required this.announcements,
    required this.events,
    required this.goals,
  });

  final String studentId;
  final List<SchoolClass> classes;
  final List<Subject> subjects;
  final List<Term> terms;
  final List<Grade> grades;
  final List<AttendanceRecord> attendance;
  final List<Remark> remarks;
  final List<Announcement> announcements;
  final List<StudentEvent> events;
  final List<StudentGoal> goals;

  double? averageForTerm(String termId) => GradeCalculator.weightedAverage(
    grades.where((grade) => grade.termId == termId),
  );

  double? averageForSubject(String termId, String subjectId) =>
      GradeCalculator.weightedAverage(
        grades.where(
          (grade) => grade.termId == termId && grade.subjectId == subjectId,
        ),
      );

  double? get attendanceRate {
    final eligibleRecords = attendance
        .where((record) => record.status != AttendanceStatus.excused)
        .toList(growable: false);
    if (eligibleRecords.isEmpty) return null;
    final attendedCount = eligibleRecords
        .where(
          (record) =>
              record.status == AttendanceStatus.present ||
              record.status == AttendanceStatus.late,
        )
        .length;
    return attendedCount / eligibleRecords.length;
  }

  List<StudentEvent> get upcomingEvents {
    final now = DateTime.now();
    return events
        .where((event) => !event.startsAt.isBefore(now))
        .toList(growable: false)
      ..sort((first, second) => first.startsAt.compareTo(second.startsAt));
  }

  List<AttendanceRecord> get recentAttendance =>
      attendance.toList(growable: false)
        ..sort((first, second) => second.date.compareTo(first.date));

  List<Remark> get recentRemarks =>
      remarks.toList(growable: false)
        ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

  List<Announcement> get recentAnnouncements =>
      announcements.toList(growable: false)
        ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

  double? currentValueFor(StudentGoalMetric metric) => switch (metric) {
    StudentGoalMetric.termAverage =>
      terms.isEmpty ? null : averageForTerm(terms.last.id),
    StudentGoalMetric.attendance =>
      attendanceRate == null ? null : attendanceRate! * 100,
  };
}
