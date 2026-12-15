import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/data/demo_school_repository.dart';
import '../../school/domain/school_models.dart';
import '../data/demo_admin_repository.dart';
import '../data/firebase_admin_repository.dart';
import '../domain/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final schoolRepository = ref.watch(schoolRepositoryProvider);
  if (schoolRepository is DemoSchoolRepository) {
    return DemoAdminRepository(schoolRepository);
  }
  return FirebaseAdminRepository(
    firestore: FirebaseFirestore.instance,
    functions: FirebaseFunctions.instance,
  );
});

final adminUsersProvider = FutureProvider.family<List<AppUser>, String>((
  ref,
  query,
) {
  return ref.watch(adminRepositoryProvider).getUsers(searchQuery: query);
});

final adminClassesProvider = FutureProvider<List<SchoolClass>>(
  (ref) => ref.watch(adminRepositoryProvider).getClasses(),
);

final adminSubjectsProvider = FutureProvider<List<Subject>>(
  (ref) => ref.watch(adminRepositoryProvider).getSubjects(),
);

final adminTermsProvider = FutureProvider<List<Term>>(
  (ref) => ref.watch(adminRepositoryProvider).getTerms(),
);

final adminAssignmentsProvider = FutureProvider<List<TeachingAssignment>>(
  (ref) => ref.watch(adminRepositoryProvider).getTeachingAssignments(),
);

final adminAnnouncementsProvider = FutureProvider<List<Announcement>>(
  (ref) => ref.watch(adminRepositoryProvider).getAnnouncements(),
);

final adminOverviewProvider = FutureProvider<AdminOverview>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  final schoolRepository = ref.watch(schoolRepositoryProvider);
  final usersFuture = repository.getUsers();
  final classesFuture = repository.getClasses();
  final gradesFuture = schoolRepository.getGrades();
  final attendanceFuture = schoolRepository.getAttendance();
  final users = await usersFuture;
  final classes = await classesFuture;
  final grades = await gradesFuture;
  final attendance = await attendanceFuture;
  final studentUsers = users.where(
    (user) => user.role == UserRole.student && user.isActive,
  );

  final studentPerformance = studentUsers
      .map((user) {
        final studentGrades = grades
            .where((grade) => grade.studentId == user.id && grade.maxScore > 0)
            .toList(growable: false);
        final average = studentGrades.isEmpty
            ? null
            : studentGrades
                      .map((grade) => grade.score / grade.maxScore * 100)
                      .reduce((first, second) => first + second) /
                  studentGrades.length;
        final studentAttendance = attendance
            .where((record) => record.studentId == user.id)
            .where((record) => record.status != AttendanceStatus.excused)
            .toList(growable: false);
        final attendanceRate = studentAttendance.isEmpty
            ? null
            : studentAttendance
                      .where(
                        (record) =>
                            record.status == AttendanceStatus.present ||
                            record.status == AttendanceStatus.late,
                      )
                      .length /
                  studentAttendance.length;
        return StudentPerformance(
          user: user,
          averageGrade: average,
          attendanceRate: attendanceRate,
        );
      })
      .toList(growable: false);

  final gradesWithScores = grades.where((grade) => grade.maxScore > 0).toList();
  final overallGrade = gradesWithScores.isEmpty
      ? null
      : gradesWithScores
                .map((grade) => grade.score / grade.maxScore * 100)
                .reduce((first, second) => first + second) /
            gradesWithScores.length;
  final eligibleAttendance = attendance
      .where((record) => record.status != AttendanceStatus.excused)
      .toList(growable: false);
  final overallAttendance = eligibleAttendance.isEmpty
      ? null
      : eligibleAttendance
                .where(
                  (record) =>
                      record.status == AttendanceStatus.present ||
                      record.status == AttendanceStatus.late,
                )
                .length /
            eligibleAttendance.length;
  final topPerformers =
      studentPerformance.where((item) => item.averageGrade != null).toList()
        ..sort(
          (first, second) =>
              second.averageGrade!.compareTo(first.averageGrade!),
        );
  final atRisk =
      studentPerformance
          .where(
            (item) =>
                (item.averageGrade != null && item.averageGrade! < 70) ||
                (item.attendanceRate != null && item.attendanceRate! < .8),
          )
          .toList()
        ..sort((first, second) {
          final firstScore = first.averageGrade ?? 0;
          final secondScore = second.averageGrade ?? 0;
          return firstScore.compareTo(secondScore);
        });

  return AdminOverview(
    users: users,
    classes: classes,
    grades: grades,
    attendance: attendance,
    studentCount: studentUsers.length,
    averageGrade: overallGrade,
    attendanceRate: overallAttendance,
    topPerformers: topPerformers.take(5).toList(growable: false),
    atRiskStudents: atRisk,
  );
});

class AdminOverview {
  const AdminOverview({
    required this.users,
    required this.classes,
    required this.grades,
    required this.attendance,
    required this.studentCount,
    required this.averageGrade,
    required this.attendanceRate,
    required this.topPerformers,
    required this.atRiskStudents,
  });

  final List<AppUser> users;
  final List<SchoolClass> classes;
  final List<Grade> grades;
  final List<AttendanceRecord> attendance;
  final int studentCount;
  final double? averageGrade;
  final double? attendanceRate;
  final List<StudentPerformance> topPerformers;
  final List<StudentPerformance> atRiskStudents;
}

class StudentPerformance {
  const StudentPerformance({
    required this.user,
    required this.averageGrade,
    required this.attendanceRate,
  });

  final AppUser user;
  final double? averageGrade;
  final double? attendanceRate;
}
