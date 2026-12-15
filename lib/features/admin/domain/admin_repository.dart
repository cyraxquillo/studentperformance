import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';

abstract interface class AdminRepository {
  Future<List<AppUser>> getUsers({String searchQuery = ''});

  Future<AppUser> createUser({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  });

  Future<AppUser> updateUser(AppUser user);

  Future<void> setUserActive({required String userId, required bool active});

  Future<List<SchoolClass>> getClasses();

  Future<void> saveClass(SchoolClass schoolClass);

  Future<void> deleteClass(String classId);

  Future<List<Subject>> getSubjects();

  Future<void> saveSubject(Subject subject);

  Future<void> deleteSubject(String subjectId);

  Future<List<Term>> getTerms();

  Future<void> saveTerm(Term term);

  Future<void> deleteTerm(String termId);

  Future<List<TeachingAssignment>> getTeachingAssignments();

  Future<void> assignTeacherToSubject({
    required String teacherId,
    required String classId,
    required String subjectId,
  });

  Future<void> linkParentToStudent({
    required String parentId,
    required String studentId,
  });

  Future<List<Announcement>> getAnnouncements();

  Future<Announcement> postAnnouncement({
    required String title,
    required String body,
    required String authorId,
    required List<UserRole> roles,
    required List<String> classIds,
  });
}
