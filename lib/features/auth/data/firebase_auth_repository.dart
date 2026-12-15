import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/auth_repository.dart';
import '../domain/portal_user.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({required this._auth, required this._firestore});

  final firebase.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Stream<AppUser?> get authStateChanges =>
      _auth.authStateChanges().asyncMap(_loadProfile);

  @override
  Future<AppUser?> get currentUser => _loadProfile(_auth.currentUser);

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthRepositoryException(
          'Authentication did not return a user.',
        );
      }

      final profile = await _loadProfile(firebaseUser);
      if (profile == null) {
        await _auth.signOut();
        throw const AuthRepositoryException(
          'Your school profile was not found. Contact your school administrator.',
        );
      }
      if (!profile.isActive) {
        await _auth.signOut();
        throw const AuthRepositoryException(
          'This school account is inactive. Contact your school administrator.',
        );
      }
      return profile;
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthRepositoryException(_authMessage(error.code));
    } on FirebaseException catch (error) {
      throw AuthRepositoryException(
        'Could not load your school profile (${error.code}).',
      );
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthRepositoryException(_authMessage(error.code));
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AuthRepositoryException(
        'Sign in again before changing your password.',
      );
    }

    try {
      final credential = firebase.EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthRepositoryException(_authMessage(error.code));
    }
  }

  Future<AppUser?> _loadProfile(firebase.User? user) async {
    if (user == null) return null;

    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    final profile = AppUser.fromMap(snapshot.id, data);
    return profile.isActive ? profile : null;
  }

  String _authMessage(String code) => switch (code) {
    'invalid-email' => 'Enter a valid email address.',
    'user-disabled' => 'This account has been disabled.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'Email or password is incorrect.',
    'too-many-requests' => 'Too many sign-in attempts. Try again later.',
    'network-request-failed' => 'Network unavailable. Check your connection.',
    'email-not-found' => 'No account exists for that email address.',
    _ => 'Authentication failed ($code). Please try again.',
  };
}
