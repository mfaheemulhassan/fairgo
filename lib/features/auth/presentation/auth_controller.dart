import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../data/auth_repository.dart';
import '../domain/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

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
        state = state.copyWith(isLoading: false);
      }
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.signInWithEmail(email: email, password: password);
      state = state.copyWith(
        user: user,
        isLoading: false,
        isDemoMode: false,
        hasSelectedRole: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(e),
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
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(e),
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.signInWithGoogle();
      state = state.copyWith(
        user: user,
        isLoading: false,
        isDemoMode: false,
        hasSelectedRole: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(e),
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

  Future<void> selectRole(UserRole role) async {
    final current = state.user;
    if (current == null) return;
    final updated = current.copyWith(role: role);
    state = state.copyWith(user: updated, hasSelectedRole: true);
    if (!state.isDemoMode && ref.read(firebaseReadyProvider)) {
      try {
        await _repo.updateUserProfile(updated);
      } catch (_) {}
    }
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
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(e),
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

  String _friendlyError(Object e) {
    final raw = e.toString().replaceFirst('Exception: ', '');
    if (raw.contains('invalid-credential') || raw.contains('wrong-password')) {
      return 'Incorrect email or password.';
    }
    if (raw.contains('email-already-in-use')) {
      return 'An account already exists for that email.';
    }
    if (raw.contains('weak-password')) {
      return 'Password should be at least 6 characters.';
    }
    if (raw.contains('network-request-failed')) {
      return 'Network error. Please check your connection.';
    }
    return raw;
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
