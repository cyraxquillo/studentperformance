import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';

final parentProgressProvider = FutureProvider<ParentProgress>((ref) async {
  final parent = ref.watch(authUserProvider).value;
  if (parent == null || parent.role != UserRole.parent) {
    throw StateError('Parent access is required.');
  }
  final repository = ref.watch(schoolRepositoryProvider);
  final childrenFuture = repository.getLinkedChildren(
    childIds: parent.childIds,
  );
  final classesFuture = repository.getClasses();
  final subjectsFuture = repository.getSubjects();
  final termsFuture = repository.getTerms();
  final gradesFuture = repository.getGrades();
  final attendanceFuture = repository.getAttendance();
  final remarksFuture = repository.getRemarks();
  final announcementsFuture = repository.getAnnouncements(
    role: UserRole.parent,
  );

  final children = await childrenFuture;
  final classes = await classesFuture;
  final subjects = await subjectsFuture;
  final terms = (await termsFuture).toList()
    ..sort((first, second) => first.startsAt.compareTo(second.startsAt));
  final childIds = children.map((child) => child.id).toSet();
  final grades = (await gradesFuture)
      .where((grade) => childIds.contains(grade.studentId))
      .toList(growable: false);
  final attendance = (await attendanceFuture)
      .where((record) => childIds.contains(record.studentId))
      .toList(growable: false);
  final remarks = (await remarksFuture)
      .where((remark) => childIds.contains(remark.studentId))
      .toList(growable: false);
  final announcements = await announcementsFuture;

  return ParentProgress(
    children: children,
    classes: classes,
    subjects: subjects,
    terms: terms,
    grades: grades,
    attendance: attendance,
    remarks: remarks,
    announcements: announcements,
  );
});

class ParentProgress {
  const ParentProgress({
    required this.children,
    required this.classes,
    required this.subjects,
    required this.terms,
    required this.grades,
    required this.attendance,
    required this.remarks,
    required this.announcements,
  });

  final List<AppUser> children;
  final List<SchoolClass> classes;
  final List<Subject> subjects;
  final List<Term> terms;
  final List<Grade> grades;
  final List<AttendanceRecord> attendance;
  final List<Remark> remarks;
  final List<Announcement> announcements;

  ParentChildProgress? child(String childId) {
    final selectedChild = children
        .where((item) => item.id == childId)
        .firstOrNull;
    if (selectedChild == null) return null;
    final childClasses = classes
        .where((schoolClass) => schoolClass.studentIds.contains(childId))
        .toList(growable: false);
    final classIds = childClasses.map((item) => item.id).toSet();
    return ParentChildProgress(
      child: selectedChild,
      classes: childClasses,
      subjects: subjects,
      terms: terms,
      grades: grades
          .where((grade) => grade.studentId == childId)
          .toList(growable: false),
      attendance: attendance
          .where((record) => record.studentId == childId)
          .toList(growable: false),
      remarks: remarks
          .where((remark) => remark.studentId == childId)
          .toList(growable: false),
      announcements: announcements
          .where(
            (announcement) =>
                announcement.classIds.isEmpty ||
                announcement.classIds.any(classIds.contains),
          )
          .toList(growable: false),
    );
  }
}

class ParentChildProgress {
  const ParentChildProgress({
    required this.child,
    required this.classes,
    required this.subjects,
    required this.terms,
    required this.grades,
    required this.attendance,
    required this.remarks,
    required this.announcements,
  });

  final AppUser child;
  final List<SchoolClass> classes;
  final List<Subject> subjects;
  final List<Term> terms;
  final List<Grade> grades;
  final List<AttendanceRecord> attendance;
  final List<Remark> remarks;
  final List<Announcement> announcements;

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

  List<AttendanceRecord> get recentAttendance =>
      attendance.toList(growable: false)
        ..sort((first, second) => second.date.compareTo(first.date));

  List<Remark> get recentRemarks =>
      remarks.toList(growable: false)
        ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

  List<Announcement> get recentAnnouncements =>
      announcements.toList(growable: false)
        ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

  List<ParentAlert> get alerts {
    final result = <ParentAlert>[];
    if (terms.isNotEmpty) {
      final term = terms.last;
      final termAverage = averageForTerm(term.id);
      if (termAverage != null && termAverage < 70) {
        result.add(
          ParentAlert(
            title: 'Low term average',
            message:
                '${term.name} average is ${termAverage.toStringAsFixed(1)}%.',
            isUrgent: true,
          ),
        );
      }
      for (final subject in subjects) {
        final average = averageForSubject(term.id, subject.id);
        if (average != null && average < 60) {
          result.add(
            ParentAlert(
              title: 'Low grade in ${subject.name}',
              message:
                  '${subject.name} average is ${average.toStringAsFixed(1)}% for ${term.name}.',
              isUrgent: true,
            ),
          );
        }
      }
    }

    final absences = attendance
        .where((record) => record.status == AttendanceStatus.absent)
        .toList(growable: false);
    if (absences.isNotEmpty) {
      final latestAbsence = absences.reduce(
        (first, second) => first.date.isAfter(second.date) ? first : second,
      );
      result.add(
        ParentAlert(
          title:
              '${absences.length} recorded absence${absences.length == 1 ? '' : 's'}',
          message:
              'Most recent absence: ${latestAbsence.date.toLocal().toString().split(' ').first}.',
          isUrgent: true,
        ),
      );
    }
    return result;
  }
}

class ParentAlert {
  const ParentAlert({
    required this.title,
    required this.message,
    required this.isUrgent,
  });

  final String title;
  final String message;
  final bool isUrgent;
}
