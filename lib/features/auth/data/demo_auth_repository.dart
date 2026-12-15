import 'dart:async';

import '../domain/auth_repository.dart';
import '../domain/portal_user.dart';

class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository();

  static const demoPassword = 'preview-password';

  static final users = <String, AppUser>{
    'admin@school.edu': AppUser(
      id: 'user-admin',
      email: 'admin@school.edu',
      displayName: 'Morgan Admin',
      role: UserRole.admin,
    ),
    'maya.teacher@school.edu': AppUser(
      id: 'user-maya',
      email: 'maya.teacher@school.edu',
      displayName: 'Maya Chen',
      role: UserRole.teacher,
      classIds: ['class-8a'],
    ),
    'alex.student@school.edu': AppUser(
      id: 'user-alex',
      email: 'alex.student@school.edu',
      displayName: 'Alex Student',
      role: UserRole.student,
      classIds: ['class-8a'],
    ),
    'olivia.student@school.edu': AppUser(
      id: 'user-olivia',
      email: 'olivia.student@school.edu',
      displayName: 'Olivia Park',
      role: UserRole.student,
      classIds: ['class-8a'],
    ),
    'linda.parent@school.edu': AppUser(
      id: 'user-linda',
      email: 'linda.parent@school.edu',
      displayName: 'Linda Park',
      role: UserRole.parent,
      childIds: ['user-olivia'],
      classIds: ['class-8a'],
    ),
    'taylor.parent@school.edu': AppUser(
      id: 'user-taylor',
      email: 'taylor.parent@school.edu',
      displayName: 'Taylor Morgan',
      role: UserRole.parent,
      childIds: ['user-alex', 'user-olivia'],
      classIds: ['class-8a'],
    ),
  };
  static final passwords = {
    for (final email in users.keys) email: demoPassword,
  };

  final StreamController<AppUser?> _changes =
      StreamController<AppUser?>.broadcast();
  AppUser? _signedInUser;

  @override
  Stream<AppUser?> get authStateChanges => Stream<AppUser?>.multi((controller) {
    controller.add(_signedInUser);
    final subscription = _changes.stream.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<AppUser?> get currentUser async => _signedInUser;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final normalizedEmail = email.trim().toLowerCase();
    final user = users[normalizedEmail];
    if (user == null ||
        !user.isActive ||
        passwords[normalizedEmail] != password) {
      throw const AuthRepositoryException(
        'Email or password is incorrect. Use a demo account below.',
      );
    }

    _signedInUser = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _signedInUser = null;
    _changes.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!users.containsKey(normalizedEmail)) {
      throw const AuthRepositoryException(
        'No demo account exists for that email address.',
      );
    }
    throw const AuthRepositoryException(
      'Password reset is available after connecting Firebase. '
      'Demo accounts use the password shown on the login screen.',
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    throw const AuthRepositoryException(
      'Password changes are available after connecting Firebase.',
    );
  }
}
