import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';
import 'smart_insights.dart';

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null) {
    throw StateError('Sign in before loading dashboard information.');
  }

  final repository = ref.watch(schoolRepositoryProvider);
  final classesFuture = repository.getClasses();
  final gradesFuture = repository.getGrades();
  final attendanceFuture = repository.getAttendance();
  final subjectsFuture = repository.getSubjects();
  final termsFuture = repository.getTerms();
  final announcementsFuture = repository.getAnnouncements(role: user.role);
  final notificationsFuture = repository.getNotifications(userId: user.id);
  final classes = await classesFuture;
  final grades = await gradesFuture;
  final attendance = await attendanceFuture;
  final subjects = await subjectsFuture;
  final terms = await termsFuture;
  final announcements = await announcementsFuture;
  final notifications = await notificationsFuture;

  final studentIds = switch (user.role) {
    UserRole.student => {user.id},
    UserRole.parent => user.childIds.toSet(),
    UserRole.admin || UserRole.teacher => <String>{},
  };
  final visibleClasses = classes
      .where((schoolClass) {
        return switch (user.role) {
          UserRole.admin => true,
          UserRole.teacher =>
            schoolClass.teacherIds.contains(user.id) ||
                user.classIds.contains(schoolClass.id),
          UserRole.student => schoolClass.studentIds.contains(user.id),
          UserRole.parent =>
            schoolClass.studentIds.any(user.childIds.contains) ||
                user.classIds.contains(schoolClass.id),
        };
      })
      .toList(growable: false);
  final visibleClassIds = visibleClasses.map((item) => item.id).toSet();
  final visibleGrades = grades
      .where((grade) {
        return switch (user.role) {
          UserRole.admin => true,
          UserRole.teacher => visibleClassIds.contains(grade.classId),
          UserRole.student => grade.studentId == user.id,
          UserRole.parent => studentIds.contains(grade.studentId),
        };
      })
      .toList(growable: false);
  final visibleAttendance = attendance
      .where((record) {
        return switch (user.role) {
          UserRole.admin => true,
          UserRole.teacher => visibleClassIds.contains(record.classId),
          UserRole.student => record.studentId == user.id,
          UserRole.parent => studentIds.contains(record.studentId),
        };
      })
      .toList(growable: false);

  final average = _averagePercentage(visibleGrades);
  final eligibleAttendance = visibleAttendance
      .where((record) => record.status != AttendanceStatus.excused)
      .toList(growable: false);
  final attended = eligibleAttendance
      .where(
        (record) =>
            record.status == AttendanceStatus.present ||
            record.status == AttendanceStatus.late,
      )
      .length;
  final attendanceRate = eligibleAttendance.isEmpty
      ? null
      : attended / eligibleAttendance.length;
  final studentCount = visibleClasses
      .expand((schoolClass) => schoolClass.studentIds)
      .toSet()
      .length;
  final unreadCount = notifications.where((item) => !item.isRead).length;

  final primaryValue = switch (user.role) {
    UserRole.admin => '$studentCount',
    UserRole.teacher => '${visibleClasses.length}',
    UserRole.student || UserRole.parent => _formatPercentage(average),
  };
  final primaryCaption = switch (user.role) {
    UserRole.admin =>
      '${visibleClasses.length} ${visibleClasses.length == 1 ? 'class' : 'classes'}',
    UserRole.teacher =>
      '$studentCount ${studentCount == 1 ? 'student' : 'students'} across your classes',
    UserRole.student =>
      visibleGrades.isEmpty
          ? 'No grades recorded yet'
          : 'Across your recorded grades',
    UserRole.parent =>
      visibleGrades.isEmpty
          ? 'No grades recorded yet'
          : 'Across your linked children',
  };
  final attendanceValue = attendanceRate == null
      ? '—'
      : '${(attendanceRate * 100).round()}%';
  final insights = SmartInsights.generate(
    grades: visibleGrades,
    attendance: visibleAttendance,
    terms: terms,
    subjects: subjects,
  );

  return DashboardSummary(
    primaryValue: primaryValue,
    primaryCaption: primaryCaption,
    attendanceValue: attendanceValue,
    attendanceCaption: attendanceRate == null
        ? 'No attendance records yet'
        : '$attended of ${eligibleAttendance.length} attended records',
    updatesValue: '${unreadCount + announcements.length}',
    updatesCaption: announcements.isEmpty
        ? 'No new announcements'
        : '${announcements.length} announcements',
    attendanceProgress: attendanceRate,
    insights: insights,
  );
});

class DashboardSummary {
  const DashboardSummary({
    required this.primaryValue,
    required this.primaryCaption,
    required this.attendanceValue,
    required this.attendanceCaption,
    required this.updatesValue,
    required this.updatesCaption,
    required this.attendanceProgress,
    required this.insights,
  });

  final String primaryValue;
  final String primaryCaption;
  final String attendanceValue;
  final String attendanceCaption;
  final String updatesValue;
  final String updatesCaption;
  final double? attendanceProgress;
  final List<SmartInsight> insights;
}

double? _averagePercentage(List<Grade> grades) {
  final validGrades = grades.where((grade) => grade.maxScore > 0).toList();
  if (validGrades.isEmpty) return null;

  final total = validGrades.fold<double>(
    0,
    (sum, grade) => sum + grade.score / grade.maxScore * 100,
  );
  return total / validGrades.length;
}

String _formatPercentage(double? value) =>
    value == null ? '—' : '${value.toStringAsFixed(1)}%';
