import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../data/auth_repository.dart';
import '../domain/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

/// Maps raw Firebase Auth/Firestore exceptions to friendly user messages.
/// Never leaks raw error codes to the UI.
String mapAuthErrorToMessage(Object e) {
  final raw = e.toString().toLowerCase();
  if (raw.contains('configuration-not-found') ||
      raw.contains('operation-not-allowed')) {
    return "Sign-in isn't enabled for this project yet, please contact the admin.";
  }
  if (raw.contains('invalid-credential') ||
      raw.contains('wrong-password') ||
      raw.contains('user-not-found')) {
    return 'Incorrect email or password. Please try again.';
  }
  if (raw.contains('email-already-in-use')) {
    return 'An account already exists with this email. Try signing in instead.';
  }
  if (raw.contains('weak-password')) {
    return 'Please choose a stronger password (at least 6 characters).';
  }
  if (raw.contains('invalid-email')) {
    return 'Please enter a valid email address.';
  }
  if (raw.contains('too-many-requests')) {
    return 'Too many attempts. Please wait a moment and try again.';
  }
  if (raw.contains('popup-closed-by-user') || raw.contains('canceled')) {
    return 'Sign-in was cancelled.';
  }
  if (raw.contains('permission-denied')) {
    return 'Could not save your profile due to database permissions. Please contact the admin.';
  }
  if (raw.contains('network-request-failed') || raw.contains('unavailable')) {
    return 'Network error. Please check your internet connection.';
  }
  return 'Something went wrong during sign-in. Please try again.';
}

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.isDemoMode = false,
    this.hasSelectedRole = false,
    this.errorMessage,
  });

  final UserModel? user;
  final bool isLoading;
  final bool isDemoMode;
  final bool hasSelectedRole;
  final String? errorMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UserModel? user,
    bool clearUser = false,
    bool? isLoading,
    bool? isDemoMode,
    bool? hasSelectedRole,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      hasSelectedRole: hasSelectedRole ?? this.hasSelectedRole,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restoreSession);
    return const AuthState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _restoreSession() async {
    if (!ref.read(firebaseReadyProvider)) return;
    try {
      final fbUser = _repo.currentFirebaseUser;
      if (fbUser == null) return;
      state = state.copyWith(isLoading: true, clearError: true);
      final profile = await _repo.fetchUserProfile(fbUser.uid);
      if (profile != null) {
        state = state.copyWith(
          user: profile,
          isLoading: false,
          hasSelectedRole: true,
        );
      } else {
        // Profile document missing — create a baseline profile and ask user to choose role.
        final created = UserModel(
          uid: fbUser.uid,
          email: fbUser.email ?? '',
          name: fbUser.displayName ?? 'FairGo User',
          phone: fbUser.phoneNumber ?? '',
          photoUrl: fbUser.photoURL ?? '',
          createdAt: DateTime.now(),
        );
        await _repo.updateUserProfile(created);
        state = state.copyWith(
          user: created,
          isLoading: false,
          hasSelectedRole: false,
        );
      }
    } catch (e) {
      debugPrint('Restore session failed: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result =
          await _repo.signInWithEmail(email: email, password: password);
      state = state.copyWith(
        user: result.user,
        isLoading: false,
        isDemoMode: false,
        // If profile was missing and just created, route user to Role Selection!
        hasSelectedRole: !result.isNewProfile,
      );
      return true;
    } catch (e) {
      debugPrint('Email sign-in error: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthErrorToMessage(e),
      );
      return false;
    }
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    String phone = '',
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.signUpWithEmail(
        email: email,
        password: password,
        name: name,
        phone: phone,
      );
      state = state.copyWith(
        user: user,
        isLoading: false,
        isDemoMode: false,
        hasSelectedRole: false,
      );
      return true;
    } catch (e) {
      debugPrint('Email sign-up error: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthErrorToMessage(e),
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.signInWithGoogle();
      state = state.copyWith(
        user: result.user,
        isLoading: false,
        isDemoMode: false,
        hasSelectedRole: !result.isNewProfile,
      );
      return true;
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthErrorToMessage(e),
      );
      return false;
    }
  }

  void enterDemoMode({UserRole role = UserRole.passenger}) {
    state = AuthState(
      user: UserModel.demo(role: role),
      isDemoMode: true,
      hasSelectedRole: false,
    );
  }

  Future<bool> selectRole(UserRole role) async {
    final current = state.user;
    if (current == null) return false;
    final updated = current.copyWith(role: role);
    state = state.copyWith(user: updated, hasSelectedRole: true, clearError: true);
    if (!state.isDemoMode && ref.read(firebaseReadyProvider)) {
      try {
        await _repo.updateUserProfile(updated);
      } catch (e) {
        debugPrint('Role save failed: $e');
        state = state.copyWith(errorMessage: mapAuthErrorToMessage(e));
        return false;
      }
    }
    return true;
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
    Uint8List? newPhotoBytes,
  }) async {
    final current = state.user;
    if (current == null) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      var photoUrl = current.photoUrl;
      if (newPhotoBytes != null &&
          !state.isDemoMode &&
          ref.read(firebaseReadyProvider)) {
        photoUrl = await _repo.uploadProfilePhoto(
          uid: current.uid,
          bytes: newPhotoBytes,
        );
      }
      final updated = current.copyWith(
        name: name.trim(),
        phone: phone.trim(),
        photoUrl: photoUrl,
      );
      if (!state.isDemoMode && ref.read(firebaseReadyProvider)) {
        await _repo.updateUserProfile(updated);
      }
      state = state.copyWith(user: updated, isLoading: false);
      return true;
    } catch (e) {
      debugPrint('Update profile error: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthErrorToMessage(e),
      );
      return false;
    }
  }

  Future<void> signOut() async {
    if (!state.isDemoMode && ref.read(firebaseReadyProvider)) {
      try {
        await _repo.signOut();
      } catch (_) {}
    }
    state = const AuthState();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
