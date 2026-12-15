import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';
import '../domain/admin_repository.dart';

class FirebaseAdminRepository implements AdminRepository {
  FirebaseAdminRepository({required this._firestore, required this._functions});

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  @override
  Future<List<AppUser>> getUsers({String searchQuery = ''}) async {
    final snapshot = await _firestore.collection('users').get();
    final query = searchQuery.trim().toLowerCase();
    return snapshot.docs
        .map((document) => AppUser.fromMap(document.id, document.data()))
        .where(
          (user) =>
              query.isEmpty ||
              user.email.toLowerCase().contains(query) ||
              user.displayName.toLowerCase().contains(query) ||
              user.role.label.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  @override
  Future<AppUser> createUser({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  }) async {
    try {
      final result = await _functions.httpsCallable('createSchoolUser').call({
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
        'role': role.routeSegment,
      });
      final uid = (result.data as Map<Object?, Object?>)['uid'] as String;
      return AppUser(
        id: uid,
        email: email.trim(),
        displayName: displayName.trim(),
        role: role,
      );
    } on FirebaseFunctionsException catch (error) {
      throw StateError(error.message ?? 'Could not create the user account.');
    }
  }

  @override
  Future<AppUser> updateUser(AppUser user) async {
    try {
      await _functions.httpsCallable('updateSchoolUserProfile').call({
        'userId': user.id,
        'email': user.email.trim(),
        'displayName': user.displayName.trim(),
        'role': user.role.routeSegment,
        'childIds': user.childIds,
        'classIds': user.classIds,
      });
      return user;
    } on FirebaseFunctionsException catch (error) {
      throw StateError(error.message ?? 'Could not update the user profile.');
    }
  }

  @override
  Future<void> setUserActive({
    required String userId,
    required bool active,
  }) async {
    try {
      await _functions.httpsCallable('setSchoolUserActive').call({
        'userId': userId,
        'active': active,
      });
    } on FirebaseFunctionsException catch (error) {
      throw StateError(error.message ?? 'Could not update account status.');
    }
  }

  @override
  Future<List<SchoolClass>> getClasses() =>
      _read('classes', SchoolClass.fromMap);

  @override
  Future<void> saveClass(SchoolClass schoolClass) async {
    await _firestore
        .collection('classes')
        .doc(schoolClass.id)
        .set(schoolClass.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteClass(String classId) async {
    for (final collection in ['grades', 'attendance', 'enrollments']) {
      final references = await _firestore
          .collection(collection)
          .where('classId', isEqualTo: classId)
          .limit(1)
          .get();
      if (references.docs.isNotEmpty) {
        throw StateError(
          'This class has academic records and cannot be deleted.',
        );
      }
    }

    final assignments = await _firestore
        .collection('teachingAssignments')
        .where('classId', isEqualTo: classId)
        .get();
    final batch = _firestore.batch();
    batch.delete(_firestore.collection('classes').doc(classId));
    for (final assignment in assignments.docs) {
      batch.delete(assignment.reference);
    }
    await batch.commit();
  }

  @override
  Future<List<Subject>> getSubjects() => _read('subjects', Subject.fromMap);

  @override
  Future<void> saveSubject(Subject subject) => _firestore
      .collection('subjects')
      .doc(subject.id)
      .set(subject.toMap(), SetOptions(merge: true));

  @override
  Future<void> deleteSubject(String subjectId) async {
    for (final reference in [
      await _firestore
          .collection('grades')
          .where('subjectId', isEqualTo: subjectId)
          .limit(1)
          .get(),
      await _firestore
          .collection('teachingAssignments')
          .where('subjectId', isEqualTo: subjectId)
          .limit(1)
          .get(),
      await _firestore
          .collection('classes')
          .where('subjectIds', arrayContains: subjectId)
          .limit(1)
          .get(),
    ]) {
      if (reference.docs.isNotEmpty) {
        throw StateError(
          'This subject is assigned to classes or has grades and cannot be deleted.',
        );
      }
    }
    await _firestore.collection('subjects').doc(subjectId).delete();
  }

  @override
  Future<List<Term>> getTerms() => _read('terms', Term.fromMap);

  @override
  Future<void> saveTerm(Term term) => _firestore
      .collection('terms')
      .doc(term.id)
      .set(term.toMap(), SetOptions(merge: true));

  @override
  Future<void> deleteTerm(String termId) async {
    for (final collection in ['grades', 'enrollments']) {
      final references = await _firestore
          .collection(collection)
          .where('termId', isEqualTo: termId)
          .limit(1)
          .get();
      if (references.docs.isNotEmpty) {
        throw StateError(
          'This term has grades or enrollments and cannot be deleted.',
        );
      }
    }
    await _firestore.collection('terms').doc(termId).delete();
  }

  @override
  Future<List<TeachingAssignment>> getTeachingAssignments() =>
      _read('teachingAssignments', TeachingAssignment.fromMap);

  @override
  Future<void> assignTeacherToSubject({
    required String teacherId,
    required String classId,
    required String subjectId,
  }) async {
    final userRef = _firestore.collection('users').doc(teacherId);
    final classRef = _firestore.collection('classes').doc(classId);
    final subjectRef = _firestore.collection('subjects').doc(subjectId);
    final assignmentId = '${classId}_${subjectId}_$teacherId';
    final assignmentRef = _firestore
        .collection('teachingAssignments')
        .doc(assignmentId);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final classSnapshot = await transaction.get(classRef);
      final subjectSnapshot = await transaction.get(subjectRef);
      final userData = userSnapshot.data();
      final classData = classSnapshot.data();
      if (userData == null ||
          userData['role'] != UserRole.teacher.routeSegment ||
          userData['isActive'] != true) {
        throw StateError('Select an active teacher account.');
      }
      if (classData == null || !subjectSnapshot.exists) {
        throw StateError('Select an existing class and subject.');
      }

      final teacherIds = List<String>.from(
        classData['teacherIds'] as List? ?? const [],
      )..add(teacherId);
      final subjectIds = List<String>.from(
        classData['subjectIds'] as List? ?? const [],
      )..add(subjectId);
      final classIds = List<String>.from(
        userData['classIds'] as List? ?? const [],
      )..add(classId);
      transaction.update(classRef, {
        'teacherIds': teacherIds.toSet().toList(),
        'subjectIds': subjectIds.toSet().toList(),
      });
      transaction.update(userRef, {'classIds': classIds.toSet().toList()});
      transaction.set(assignmentRef, {
        'teacherId': teacherId,
        'classId': classId,
        'subjectId': subjectId,
      });
    });
  }

  @override
  Future<void> linkParentToStudent({
    required String parentId,
    required String studentId,
  }) async {
    final parentRef = _firestore.collection('users').doc(parentId);
    final studentRef = _firestore.collection('users').doc(studentId);
    await _firestore.runTransaction((transaction) async {
      final parentSnapshot = await transaction.get(parentRef);
      final studentSnapshot = await transaction.get(studentRef);
      final parentData = parentSnapshot.data();
      final studentData = studentSnapshot.data();
      if (parentData == null ||
          parentData['role'] != UserRole.parent.routeSegment) {
        throw StateError('Select a parent account.');
      }
      if (studentData == null ||
          studentData['role'] != UserRole.student.routeSegment) {
        throw StateError('Select a student account.');
      }
      final childIds = List<String>.from(
        parentData['childIds'] as List? ?? const [],
      )..add(studentId);
      final classIds =
          List<String>.from(parentData['classIds'] as List? ?? const [])
            ..addAll(
              List<String>.from(studentData['classIds'] as List? ?? const []),
            );
      transaction.update(parentRef, {
        'childIds': childIds.toSet().toList(),
        'classIds': classIds.toSet().toList(),
      });
    });
  }

  @override
  Future<List<Announcement>> getAnnouncements() async {
    final snapshot = await _firestore
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map(
          (document) =>
              Announcement.fromMap(document.id, _normalize(document.data())),
        )
        .toList(growable: false);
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
    final reference = _firestore.collection('announcements').doc();
    final announcement = Announcement(
      id: reference.id,
      title: title.trim(),
      body: body.trim(),
      authorId: authorId,
      createdAt: DateTime.now(),
      roles: List.unmodifiable(roles),
      classIds: List.unmodifiable(classIds),
    );
    await reference.set({
      ...announcement.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return announcement;
  }

  Future<List<T>> _read<T>(
    String collection,
    T Function(String id, Map<String, Object?> data) decode,
  ) async {
    final snapshot = await _firestore.collection(collection).get();
    return snapshot.docs
        .map((document) => decode(document.id, _normalize(document.data())))
        .toList(growable: false);
  }

  Map<String, Object?> _normalize(Map<String, dynamic> data) =>
      data.map((key, value) => MapEntry(key, _normalizeValue(value)));

  Object? _normalizeValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is Map<String, dynamic>) return _normalize(value);
    if (value is List) return value.map(_normalizeValue).toList();
    return value;
  }
}
