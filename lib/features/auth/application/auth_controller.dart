import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/config/app_config.dart';
import '../data/demo_auth_repository.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/portal_user.dart';
import '../../school/data/demo_school_repository.dart';
import '../../school/data/firebase_school_repository.dart';
import '../../school/domain/school_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppConfig.useFirebase
      ? FirebaseAuthRepository(
          auth: firebase.FirebaseAuth.instance,
          firestore: FirebaseFirestore.instance,
        )
      : DemoAuthRepository(),
);

final schoolRepositoryProvider = Provider<SchoolRepository>(
  (ref) => AppConfig.useFirebase
      ? FirebaseSchoolRepository(
          firestore: FirebaseFirestore.instance,
          auth: firebase.FirebaseAuth.instance,
          messaging: FirebaseMessaging.instance,
        )
      : DemoSchoolRepository(),
);

final authUserProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final PortalUser? user;
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  AuthState copyWith({
    PortalUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      successMessage: clearSuccess
          ? null
          : successMessage ?? this.successMessage,
    );
  }
}

class AuthController extends Notifier<AuthState> {
  late final AuthRepository _repository;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);
    return const AuthState();
  }

  Future<void> signIn({required String email, required String password}) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final user = await _repository.signIn(email: email, password: password);
      state = AuthState(user: user);
    } on AuthRepositoryException catch (error) {
      state = AuthState(errorMessage: error.message);
    } on FormatException catch (error) {
      state = AuthState(errorMessage: error.message);
    } on Exception catch (error) {
      state = AuthState(errorMessage: 'Sign in failed: $error');
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await _repository.sendPasswordResetEmail(email);
      state = const AuthState(
        successMessage: 'Password reset email sent. Check your inbox.',
      );
    } on AuthRepositoryException catch (error) {
      state = AuthState(errorMessage: error.message);
    } on Exception catch (error) {
      state = AuthState(errorMessage: 'Password reset failed: $error');
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      state = const AuthState(successMessage: 'Password changed successfully.');
    } on AuthRepositoryException catch (error) {
      state = AuthState(errorMessage: error.message);
    } on Exception catch (error) {
      state = AuthState(errorMessage: 'Password change failed: $error');
    }
  }

  Future<void> signOut() async {
    try {
      await _repository.signOut();
      state = const AuthState();
    } on Exception catch (error) {
      state = AuthState(errorMessage: 'Sign out failed: $error');
      rethrow;
    }
  }
}
