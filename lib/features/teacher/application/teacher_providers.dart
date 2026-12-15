import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';

final teacherClassesProvider = FutureProvider<List<SchoolClass>>((ref) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null || user.role != UserRole.teacher) {
    throw StateError('Teacher access is required.');
  }
  final repository = ref.watch(schoolRepositoryProvider);
  final classesFuture = repository.getClasses();
  final assignmentsFuture = repository.getTeachingAssignments(
    teacherId: user.id,
  );
  final classes = await classesFuture;
  final assignments = await assignmentsFuture;
  final assignedClassIds = assignments
      .map((assignment) => assignment.classId)
      .toSet();
  return classes
      .where((schoolClass) => assignedClassIds.contains(schoolClass.id))
      .toList(growable: false);
});

final teacherClassDetailsProvider =
    FutureProvider.family<TeacherClassDetails, String>((ref, classId) async {
      final user = ref.watch(authUserProvider).value;
      if (user == null || user.role != UserRole.teacher) {
        throw StateError('Teacher access is required.');
      }
      final repository = ref.watch(schoolRepositoryProvider);
      final classesFuture = repository.getClasses();
      final assignmentsFuture = repository.getTeachingAssignments(
        teacherId: user.id,
      );
      final studentsFuture = repository.getStudentsForClass(classId);
      final subjectsFuture = repository.getSubjects();
      final termsFuture = repository.getTerms();
      final gradesFuture = repository.getGrades();
      final attendanceFuture = repository.getAttendance();
      final remarksFuture = repository.getRemarks();

      final classes = await classesFuture;
      final schoolClass = classes
          .where((item) => item.id == classId)
          .firstOrNull;
      if (schoolClass == null) {
        throw StateError('This class is not assigned to your account.');
      }
      final assignments = (await assignmentsFuture)
          .where((item) => item.classId == classId)
          .toList(growable: false);
      if (assignments.isEmpty) {
        throw StateError(
          'No teaching assignments are configured for this class.',
        );
      }

      final students = await studentsFuture;
      final subjects = await subjectsFuture;
      final terms = await termsFuture;
      final grades = await gradesFuture;
      final attendance = await attendanceFuture;
      final remarks = await remarksFuture;
      return TeacherClassDetails(
        schoolClass: schoolClass,
        students: students,
        assignments: assignments,
        subjects: subjects,
        terms: terms,
        grades: grades
            .where((item) => item.classId == classId)
            .toList(growable: false),
        attendance: attendance
            .where((item) => item.classId == classId)
            .toList(growable: false),
        remarks: remarks
            .where((item) => item.classId == classId)
            .toList(growable: false),
      );
    });

class TeacherClassDetails {
  const TeacherClassDetails({
    required this.schoolClass,
    required this.students,
    required this.assignments,
    required this.subjects,
    required this.terms,
    required this.grades,
    required this.attendance,
    required this.remarks,
  });

  final SchoolClass schoolClass;
  final List<AppUser> students;
  final List<TeachingAssignment> assignments;
  final List<Subject> subjects;
  final List<Term> terms;
  final List<Grade> grades;
  final List<AttendanceRecord> attendance;
  final List<Remark> remarks;

  List<Subject> get assignedSubjects {
    final subjectIds = assignments.map((assignment) => assignment.subjectId);
    return subjects
        .where((subject) => subjectIds.contains(subject.id))
        .toList(growable: false);
  }
}
