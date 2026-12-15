import '../../auth/data/demo_auth_repository.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/data/demo_school_repository.dart';
import '../../school/domain/school_models.dart';
import '../domain/admin_repository.dart';

class DemoAdminRepository implements AdminRepository {
  const DemoAdminRepository(this._schoolRepository);

  final DemoSchoolRepository _schoolRepository;

  @override
  Future<List<AppUser>> getUsers({String searchQuery = ''}) async {
    final query = searchQuery.trim().toLowerCase();
    final users = DemoAuthRepository.users.values.where((user) {
      return query.isEmpty ||
          user.email.toLowerCase().contains(query) ||
          user.displayName.toLowerCase().contains(query) ||
          user.role.label.toLowerCase().contains(query);
    }).toList()..sort((a, b) => a.displayName.compareTo(b.displayName));
    return List.unmodifiable(users);
  }

  @override
  Future<AppUser> createUser({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw const FormatException('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const FormatException('Password must be at least 8 characters.');
    }
    if (displayName.trim().isEmpty) {
      throw const FormatException('Enter the user’s name.');
    }
    if (DemoAuthRepository.users.containsKey(normalizedEmail)) {
      throw const FormatException('An account already uses that email.');
    }

    final user = AppUser(
      id: 'user-demo-${DateTime.now().microsecondsSinceEpoch}',
      email: normalizedEmail,
      displayName: displayName.trim(),
      role: role,
    );
    DemoAuthRepository.users[normalizedEmail] = user;
    DemoAuthRepository.passwords[normalizedEmail] = password;
    return user;
  }

  @override
  Future<AppUser> updateUser(AppUser user) async {
    final previousEntry = DemoAuthRepository.users.entries
        .where((entry) => entry.value.id == user.id)
        .firstOrNull;
    if (previousEntry == null) {
      throw const FormatException('This account no longer exists.');
    }
    final normalizedEmail = user.email.trim().toLowerCase();
    if (DemoAuthRepository.users.containsKey(normalizedEmail) &&
        normalizedEmail != previousEntry.key) {
      throw const FormatException('An account already uses that email.');
    }

    final updatedUser = user.copyWith(
      email: normalizedEmail,
      displayName: user.displayName.trim(),
    );
    final password = DemoAuthRepository.passwords.remove(previousEntry.key);
    DemoAuthRepository.users.remove(previousEntry.key);
    DemoAuthRepository.users[normalizedEmail] = updatedUser;
    if (password != null) {
      DemoAuthRepository.passwords[normalizedEmail] = password;
    }
    return updatedUser;
  }

  @override
  Future<void> setUserActive({
    required String userId,
    required bool active,
  }) async {
    final entry = DemoAuthRepository.users.entries
        .where((item) => item.value.id == userId)
        .firstOrNull;
    if (entry == null) throw const FormatException('User not found.');
    DemoAuthRepository.users[entry.key] = entry.value.copyWith(
      isActive: active,
    );
  }

  @override
  Future<List<SchoolClass>> getClasses() => _schoolRepository.getClasses();

  @override
  Future<void> saveClass(SchoolClass schoolClass) async {
    if (schoolClass.name.trim().isEmpty ||
        schoolClass.section.trim().isEmpty ||
        schoolClass.academicYear.trim().isEmpty) {
      throw const FormatException(
        'Class, section, and academic year are required.',
      );
    }
    _schoolRepository.upsertClass(
      schoolClass.copyWith(
        name: schoolClass.name.trim(),
        section: schoolClass.section.trim(),
        academicYear: schoolClass.academicYear.trim(),
      ),
    );
  }

  @override
  Future<void> deleteClass(String classId) async =>
      _schoolRepository.removeClass(classId);

  @override
  Future<List<Subject>> getSubjects() => _schoolRepository.getSubjects();

  @override
  Future<void> saveSubject(Subject subject) async {
    if (subject.name.trim().isEmpty || subject.code.trim().isEmpty) {
      throw const FormatException('Subject name and code are required.');
    }
    _schoolRepository.upsertSubject(
      Subject(
        id: subject.id,
        name: subject.name.trim(),
        code: subject.code.trim(),
      ),
    );
  }

  @override
  Future<void> deleteSubject(String subjectId) async {
    final grades = await _schoolRepository.getGrades();
    final classes = await getClasses();
    if (grades.any((grade) => grade.subjectId == subjectId) ||
        _schoolRepository.teachingAssignments.any(
          (assignment) => assignment.subjectId == subjectId,
        ) ||
        classes.any(
          (schoolClass) => schoolClass.subjectIds.contains(subjectId),
        )) {
      throw StateError(
        'This subject is assigned to classes or has grades and cannot be deleted.',
      );
    }
    _schoolRepository.removeSubject(subjectId);
  }

  @override
  Future<List<Term>> getTerms() => _schoolRepository.getTerms();

  @override
  Future<void> saveTerm(Term term) async {
    if (!term.endsAt.isAfter(term.startsAt)) {
      throw const FormatException(
        'Term end date must be after its start date.',
      );
    }
    _schoolRepository.upsertTerm(term);
  }

  @override
  Future<void> deleteTerm(String termId) async {
    final grades = await _schoolRepository.getGrades();
    final enrollments = await _schoolRepository.getEnrollments();
    if (grades.any((grade) => grade.termId == termId) ||
        enrollments.any((enrollment) => enrollment.termId == termId)) {
      throw StateError(
        'This term has grades or enrollments and cannot be deleted.',
      );
    }
    _schoolRepository.removeTerm(termId);
  }

  @override
  Future<List<TeachingAssignment>> getTeachingAssignments() async =>
      _schoolRepository.teachingAssignments;

  @override
  Future<void> assignTeacherToSubject({
    required String teacherId,
    required String classId,
    required String subjectId,
  }) async {
    final teacher = DemoAuthRepository.users.values
        .where((user) => user.id == teacherId)
        .firstOrNull;
    if (teacher == null || teacher.role != UserRole.teacher) {
      throw const FormatException('Select an active teacher account.');
    }
    final schoolClass = (await getClasses())
        .where((item) => item.id == classId)
        .firstOrNull;
    if (schoolClass == null) {
      throw const FormatException('Select an existing class.');
    }
    final subjects = await getSubjects();
    if (!subjects.any((subject) => subject.id == subjectId)) {
      throw const FormatException('Select an existing subject.');
    }

    final assignmentId = '${classId}_${subjectId}_$teacherId';
    _schoolRepository.assignTeachingAssignment(
      TeachingAssignment(
        id: assignmentId,
        teacherId: teacherId,
        classId: classId,
        subjectId: subjectId,
      ),
    );
    DemoAuthRepository.users[teacher.email] = teacher.copyWith(
      classIds: {...teacher.classIds, classId}.toList(),
    );
  }

  @override
  Future<void> linkParentToStudent({
    required String parentId,
    required String studentId,
  }) async {
    final parent = DemoAuthRepository.users.values
        .where((user) => user.id == parentId)
        .firstOrNull;
    final student = DemoAuthRepository.users.values
        .where((user) => user.id == studentId)
        .firstOrNull;
    if (parent == null || parent.role != UserRole.parent) {
      throw const FormatException('Select a parent account.');
    }
    if (student == null || student.role != UserRole.student) {
      throw const FormatException('Select a student account.');
    }

    DemoAuthRepository.users[parent.email] = parent.copyWith(
      childIds: {...parent.childIds, studentId}.toList(),
      classIds: {...parent.classIds, ...student.classIds}.toList(),
    );
  }

  @override
  Future<List<Announcement>> getAnnouncements() =>
      _schoolRepository.getAnnouncements();

  @override
  Future<Announcement> postAnnouncement({
    required String title,
    required String body,
    required String authorId,
    required List<UserRole> roles,
    required List<String> classIds,
  }) async {
    if (title.trim().isEmpty || body.trim().isEmpty) {
      throw const FormatException(
        'Announcement title and message are required.',
      );
    }
    if (roles.isEmpty) {
      throw const FormatException('Choose at least one audience role.');
    }
    final classList = await getClasses();
    if (classIds.any((id) => !classList.any((item) => item.id == id))) {
      throw const FormatException('An audience class no longer exists.');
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
    _schoolRepository.addAnnouncement(announcement);
    return announcement;
  }
}
