import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../auth/domain/portal_user.dart';
import '../domain/grade_calculator.dart';
import '../domain/school_models.dart';
import '../domain/school_repository.dart';

class FirebaseSchoolRepository implements SchoolRepository {
  FirebaseSchoolRepository({
    required this._firestore,
    required this._auth,
    required this._messaging,
  });

  final FirebaseFirestore _firestore;
  final firebase.FirebaseAuth _auth;
  final FirebaseMessaging _messaging;

  @override
  Future<List<SchoolClass>> getClasses() async {
    final user = _auth.currentUser;
    if (user == null) return const [];
    final data = await _loadProfile(user.uid);
    if (data == null) return const [];

    final role = UserRole.fromValue(data['role']);
    Query<Map<String, dynamic>> query = _firestore.collection('classes');
    switch (role) {
      case UserRole.admin:
        break;
      case UserRole.teacher:
        query = query.where('teacherIds', arrayContains: user.uid);
        break;
      case UserRole.student:
        query = query.where('studentIds', arrayContains: user.uid);
        break;
      case UserRole.parent:
        final childIds = List<String>.from(
          data['childIds'] as List? ?? const [],
        );
        if (childIds.isEmpty) return const [];
        final snapshots = await Future.wait(
          _chunks(childIds).map(
            (ids) => _firestore
                .collection('classes')
                .where('studentIds', arrayContainsAny: ids)
                .get(),
          ),
        );
        final documents = {
          for (final snapshot in snapshots)
            for (final document in snapshot.docs) document.id: document,
        };
        return documents.values
            .map(
              (document) =>
                  SchoolClass.fromMap(document.id, _normalize(document.data())),
            )
            .toList(growable: false);
    }

    final documents = await query.get();
    return documents.docs
        .map(
          (document) =>
              SchoolClass.fromMap(document.id, _normalize(document.data())),
        )
        .toList(growable: false);
  }

  @override
  Future<List<AppUser>> getStudentsForClass(String classId) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before opening a class.');
    final profile = await _loadProfile(user.uid);
    if (profile == null || profile['role'] != UserRole.teacher.routeSegment) {
      throw StateError('Only teachers can open a class roster.');
    }

    final classes = await getClasses();
    final schoolClass = classes.where((item) => item.id == classId).firstOrNull;
    if (schoolClass == null) {
      throw StateError('This class is not assigned to your account.');
    }
    if (schoolClass.studentIds.isEmpty) return const [];

    final documents = await Future.wait(
      schoolClass.studentIds.map(
        (studentId) => _firestore.collection('users').doc(studentId).get(),
      ),
    );
    return documents
        .where(
          (document) =>
              document.exists &&
              document.data()?['role'] == UserRole.student.routeSegment &&
              document.data()?['isActive'] == true,
        )
        .map(
          (document) =>
              AppUser.fromMap(document.id, _normalize(document.data()!)),
        )
        .toList(growable: false);
  }

  @override
  Future<List<AppUser>> getLinkedChildren({
    required List<String> childIds,
  }) async {
    final current = _auth.currentUser;
    if (current == null) return const [];
    final profile = await _loadProfile(current.uid);
    if (profile == null ||
        profile['role'] != UserRole.parent.routeSegment ||
        profile['isActive'] != true) {
      throw StateError('Only an active parent can view linked children.');
    }

    final authorizedIds = List<String>.from(
      profile['childIds'] as List? ?? const [],
    );
    if (!authorizedIds.toSet().containsAll(childIds)) {
      throw StateError('You can only view children linked to your account.');
    }
    if (childIds.isEmpty) return const [];

    final documents = await Future.wait(
      childIds.toSet().map(
        (childId) => _firestore.collection('users').doc(childId).get(),
      ),
    );
    return documents
        .where(
          (document) =>
              document.exists &&
              document.data()?['role'] == UserRole.student.routeSegment &&
              document.data()?['isActive'] == true,
        )
        .map(
          (document) =>
              AppUser.fromMap(document.id, _normalize(document.data()!)),
        )
        .toList(growable: false);
  }

  @override
  Future<List<TeachingAssignment>> getTeachingAssignments({
    String? teacherId,
  }) async {
    final current = _auth.currentUser;
    if (current == null) return const [];
    final profile = await _loadProfile(current.uid);
    if (profile == null) return const [];
    final role = UserRole.fromValue(profile['role']);
    if (role != UserRole.admin && role != UserRole.teacher) return const [];
    if (role == UserRole.teacher &&
        teacherId != null &&
        teacherId != current.uid) {
      throw StateError('Teachers can only view their own assignments.');
    }

    Query<Map<String, dynamic>> query = _firestore.collection(
      'teachingAssignments',
    );
    final requestedTeacherId = role == UserRole.teacher
        ? current.uid
        : teacherId;
    if (requestedTeacherId != null) {
      query = query.where('teacherId', isEqualTo: requestedTeacherId);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map(
          (document) => TeachingAssignment.fromMap(
            document.id,
            _normalize(document.data()),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<Subject>> getSubjects() => _read('subjects', Subject.fromMap);

  @override
  Future<List<Term>> getTerms() => _read('terms', Term.fromMap);

  @override
  Future<List<Enrollment>> getEnrollments({String? studentId}) =>
      _readStudentRecords('enrollments', Enrollment.fromMap, studentId);

  @override
  Future<List<Grade>> getGrades({String? studentId}) =>
      _readStudentRecords('grades', Grade.fromMap, studentId);

  @override
  Future<List<AttendanceRecord>> getAttendance({String? studentId}) =>
      _readStudentRecords('attendance', AttendanceRecord.fromMap, studentId);

  @override
  Future<List<Remark>> getRemarks({String? studentId}) =>
      _readStudentRecords('remarks', Remark.fromMap, studentId);

  @override
  Future<List<StudentEvent>> getStudentEvents({String? studentId}) =>
      _readStudentRecords('studentEvents', StudentEvent.fromMap, studentId);

  @override
  Future<List<StudentGoal>> getStudentGoals({String? studentId}) =>
      _readStudentGoals(studentId);

  @override
  Future<void> saveStudentGoal(StudentGoal goal) async {
    if (goal.title.trim().isEmpty ||
        !goal.target.isFinite ||
        goal.target <= 0 ||
        goal.target > 100) {
      throw const FormatException(
        'Enter a goal title and a target between 1% and 100%.',
      );
    }
    await _firestore
        .collection('studentGoals')
        .doc(goal.id)
        .set(goal.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteStudentGoal(String goalId) async {
    await _firestore.collection('studentGoals').doc(goalId).delete();
  }

  @override
  Future<void> saveGrade(Grade grade) async {
    GradeCalculator.validate(
      score: grade.score,
      maxScore: grade.maxScore,
      weight: grade.weight,
    );
    await _firestore
        .collection('grades')
        .doc(grade.id)
        .set(grade.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> saveAttendanceRecords(List<AttendanceRecord> records) async {
    for (var start = 0; start < records.length; start += 450) {
      final batch = _firestore.batch();
      final end = (start + 450).clamp(0, records.length);
      for (final record in records.sublist(start, end)) {
        batch.set(
          _firestore.collection('attendance').doc(record.id),
          record.toMap(),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
  }

  @override
  Future<void> saveRemark(Remark remark) async {
    await _firestore
        .collection('remarks')
        .doc(remark.id)
        .set(remark.toMap(), SetOptions(merge: true));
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

  @override
  Future<List<Announcement>> getAnnouncements({
    UserRole? role,
    String? classId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return const [];
    final profile = await _loadProfile(user.uid);
    if (profile == null) return const [];
    final userRole = UserRole.fromValue(profile['role']);
    if (role != null && role != userRole && userRole != UserRole.admin) {
      return const [];
    }

    final collection = _firestore.collection('announcements');
    final queries = <Query<Map<String, dynamic>>>[];
    if (userRole == UserRole.admin) {
      queries.add(collection);
    } else {
      final classIds = List<String>.from(
        profile['classIds'] as List? ?? const [],
      );
      if (classId != null && !classIds.contains(classId)) return const [];
      final visibleClassIds = classId == null ? classIds : [classId];
      queries.add(
        collection
            .where('roles', arrayContains: userRole.routeSegment)
            .where('classIds', isEqualTo: const <String>[]),
      );
      for (final id in visibleClassIds) {
        queries.add(
          collection
              .where('roles', arrayContains: userRole.routeSegment)
              .where('classIds', arrayContains: id),
        );
      }
    }

    final snapshots = await Future.wait(queries.map((query) => query.get()));
    final documents = {
      for (final snapshot in snapshots)
        for (final document in snapshot.docs) document.id: document,
    };
    return documents.values
        .map(
          (document) =>
              Announcement.fromMap(document.id, _normalize(document.data())),
        )
        .where(
          (item) =>
              role == null ||
              item.roles.contains(role) ||
              userRole == UserRole.admin,
        )
        .where(
          (item) =>
              classId == null ||
              item.classIds.isEmpty ||
              item.classIds.contains(classId),
        )
        .toList(growable: false);
  }

  @override
  Future<List<AppNotification>> getNotifications({
    required String userId,
  }) async {
    final documents = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .get();
    return documents.docs
        .map(
          (document) =>
              AppNotification.fromMap(document.id, _normalize(document.data())),
        )
        .toList(growable: false);
  }

  @override
  Future<void> markNotificationRead({
    required String userId,
    required String notificationId,
  }) async {
    final current = _auth.currentUser;
    if (current == null || current.uid != userId) {
      throw StateError('Sign in before updating notifications.');
    }
    final reference = _firestore
        .collection('notifications')
        .doc(notificationId);
    final document = await reference.get();
    if (!document.exists || document.data()?['userId'] != userId) {
      throw StateError('The selected notification does not exist.');
    }
    if (document.data()?['isRead'] == true) return;
    await reference.update({'isRead': true});
  }

  @override
  Future<bool> registerForPushNotifications({
    required String userId,
    required List<String> categories,
  }) async {
    final current = _auth.currentUser;
    if (current == null || current.uid != userId) {
      throw StateError('Sign in before enabling push notifications.');
    }
    if (kIsWeb) {
      throw UnsupportedError(
        'Push notification registration is currently configured for Android.',
      );
    }
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return false;
    }

    final registrationId = _messaging.onRegistered.first;
    await _messaging.register();
    final installationId = await registrationId.timeout(
      const Duration(seconds: 15),
    );
    await savePushToken(
      userId: userId,
      token: installationId,
      categories: categories,
    );
    return true;
  }

  @override
  Future<void> updatePushNotificationCategories({
    required String userId,
    required List<String> categories,
  }) async {
    final current = _auth.currentUser;
    if (current == null || current.uid != userId) {
      throw StateError('Sign in before changing push notification settings.');
    }
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('devices')
        .get()
        .then((devices) async {
          if (devices.docs.isEmpty) {
            throw StateError('No push notification device is registered.');
          }
          final batch = _firestore.batch();
          for (final device in devices.docs) {
            batch.update(device.reference, {
              'notificationCategories': categories.toSet().toList(),
            });
          }
          await batch.commit();
        });
  }

  @override
  Future<void> savePushToken({
    required String userId,
    required String token,
    required List<String> categories,
  }) async {
    final current = _auth.currentUser;
    if (current == null || current.uid != userId) {
      throw StateError('Sign in before saving a push notification device.');
    }
    if (token.isEmpty) {
      throw const FormatException('The push notification token is empty.');
    }
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('devices')
        .doc(token)
        .set({
          'installationId': token,
          'platform': defaultTargetPlatform.name,
          'notificationCategories': categories.toSet().toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  @override
  Future<void> unregisterFromPushNotifications({required String userId}) async {
    final current = _auth.currentUser;
    if (current == null || current.uid != userId) {
      throw StateError('Sign in before disabling push notifications.');
    }
    final registrationIdFuture = _messaging.onUnregistered.first;
    await _messaging.unregister();
    final installationId = await registrationIdFuture.timeout(
      const Duration(seconds: 15),
    );
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('devices')
        .doc(installationId)
        .delete();
  }

  Future<List<T>> _read<T>(
    String collection,
    T Function(String id, Map<String, Object?> data) decode,
  ) async {
    final documents = await _firestore.collection(collection).get();
    return documents.docs
        .map((document) => decode(document.id, _normalize(document.data())))
        .toList(growable: false);
  }

  Future<List<T>> _readStudentRecords<T>(
    String collection,
    T Function(String id, Map<String, Object?> data) decode,
    String? requestedStudentId,
  ) async {
    final current = _auth.currentUser;
    if (current == null) return const [];
    final data = await _loadProfile(current.uid);
    if (data == null) return const [];
    final role = UserRole.fromValue(data['role']);

    List<String>? scopedStudentIds;
    List<String>? scopedClassIds;
    switch (role) {
      case UserRole.admin:
        break;
      case UserRole.teacher:
        final classes = await _firestore
            .collection('classes')
            .where('teacherIds', arrayContains: current.uid)
            .get();
        scopedClassIds = classes.docs.map((document) => document.id).toList();
        break;
      case UserRole.student:
        scopedStudentIds = [current.uid];
        break;
      case UserRole.parent:
        scopedStudentIds = List<String>.from(
          data['childIds'] as List? ?? const [],
        );
        break;
    }

    if (requestedStudentId != null) {
      final canRequestStudent =
          role == UserRole.admin ||
          role == UserRole.teacher ||
          scopedStudentIds?.contains(requestedStudentId) == true;
      if (!canRequestStudent) return const [];
    }
    if (scopedStudentIds != null && scopedStudentIds.isEmpty) {
      return const [];
    }
    if (scopedClassIds != null && scopedClassIds.isEmpty) return const [];

    final membershipField = scopedClassIds != null
        ? 'classId'
        : scopedStudentIds == null
        ? null
        : 'studentId';
    final membershipIds = scopedClassIds ?? scopedStudentIds;
    final groups = membershipIds == null
        ? <List<String>?>[null]
        : _chunks(membershipIds);
    final snapshots = await Future.wait(
      groups.map((ids) {
        Query<Map<String, dynamic>> query = _firestore.collection(collection);
        if (ids != null) {
          query = ids.length == 1
              ? query.where(membershipField!, isEqualTo: ids.single)
              : query.where(membershipField!, whereIn: ids);
        }
        if (requestedStudentId != null) {
          query = query.where('studentId', isEqualTo: requestedStudentId);
        }
        return query.get();
      }),
    );
    final documents = {
      for (final snapshot in snapshots)
        for (final document in snapshot.docs) document.id: document,
    };
    return documents.values
        .map((document) => decode(document.id, _normalize(document.data())))
        .toList(growable: false);
  }

  Future<List<StudentGoal>> _readStudentGoals(
    String? requestedStudentId,
  ) async {
    final current = _auth.currentUser;
    if (current == null) return const [];
    final data = await _loadProfile(current.uid);
    if (data == null) return const [];
    final role = UserRole.fromValue(data['role']);

    List<String>? allowedStudentIds;
    switch (role) {
      case UserRole.admin:
        break;
      case UserRole.student:
        allowedStudentIds = [current.uid];
        break;
      case UserRole.parent:
        allowedStudentIds = List<String>.from(
          data['childIds'] as List? ?? const [],
        );
        break;
      case UserRole.teacher:
        return const [];
    }
    if (requestedStudentId != null &&
        allowedStudentIds != null &&
        !allowedStudentIds.contains(requestedStudentId)) {
      return const [];
    }
    final studentIds = requestedStudentId == null
        ? allowedStudentIds
        : [requestedStudentId];
    if (studentIds != null && studentIds.isEmpty) return const [];

    final collection = _firestore.collection('studentGoals');
    final snapshots = studentIds == null
        ? [await collection.get()]
        : await Future.wait(
            _chunks(studentIds).map((ids) {
              final query = ids.length == 1
                  ? collection.where('studentId', isEqualTo: ids.single)
                  : collection.where('studentId', whereIn: ids);
              return query.get();
            }),
          );
    final documents = {
      for (final snapshot in snapshots)
        for (final document in snapshot.docs) document.id: document,
    };
    return documents.values
        .map(
          (document) =>
              StudentGoal.fromMap(document.id, _normalize(document.data())),
        )
        .toList(growable: false);
  }

  Future<Map<String, Object?>?> _loadProfile(String userId) async {
    final profile = await _firestore.collection('users').doc(userId).get();
    final data = profile.data();
    return data == null ? null : _normalize(data);
  }

  List<List<String>> _chunks(List<String> values) => [
    for (var start = 0; start < values.length; start += 30)
      values.skip(start).take(30).toList(growable: false),
  ];

  Map<String, Object?> _normalize(Map<String, dynamic> data) =>
      data.map((key, value) => MapEntry(key, _normalizeValue(value)));

  Object? _normalizeValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is Map<String, dynamic>) return _normalize(value);
    if (value is List) return value.map(_normalizeValue).toList();
    return value;
  }
}
