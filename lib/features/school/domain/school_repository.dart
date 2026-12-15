import '../../auth/domain/portal_user.dart';
import 'school_models.dart';

abstract interface class SchoolRepository {
  Future<List<SchoolClass>> getClasses();

  Future<List<AppUser>> getStudentsForClass(String classId);

  Future<List<AppUser>> getLinkedChildren({required List<String> childIds});

  Future<List<TeachingAssignment>> getTeachingAssignments({String? teacherId});

  Future<List<Subject>> getSubjects();

  Future<List<Term>> getTerms();

  Future<List<Enrollment>> getEnrollments({String? studentId});

  Future<List<Grade>> getGrades({String? studentId});

  Future<List<AttendanceRecord>> getAttendance({String? studentId});

  Future<List<Remark>> getRemarks({String? studentId});

  Future<List<StudentEvent>> getStudentEvents({String? studentId});

  Future<List<StudentGoal>> getStudentGoals({String? studentId});

  Future<void> saveStudentGoal(StudentGoal goal);

  Future<void> deleteStudentGoal(String goalId);

  Future<void> saveGrade(Grade grade);

  Future<void> saveAttendanceRecords(List<AttendanceRecord> records);

  Future<void> saveRemark(Remark remark);

  Future<Announcement> postAnnouncement({
    required String title,
    required String body,
    required String authorId,
    required List<UserRole> roles,
    required List<String> classIds,
  });

  Future<List<Announcement>> getAnnouncements({
    UserRole? role,
    String? classId,
  });

  Future<List<AppNotification>> getNotifications({required String userId});

  Future<bool> registerForPushNotifications({
    required String userId,
    required List<String> categories,
  });

  Future<void> updatePushNotificationCategories({
    required String userId,
    required List<String> categories,
  });

  Future<void> savePushToken({
    required String userId,
    required String token,
    required List<String> categories,
  });

  Future<void> unregisterFromPushNotifications({required String userId});

  Future<void> markNotificationRead({
    required String userId,
    required String notificationId,
  });
}
