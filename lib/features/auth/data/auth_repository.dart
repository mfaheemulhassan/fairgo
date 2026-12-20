import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';
import '../domain/user_model.dart';

class AuthSignInResult {
  const AuthSignInResult({
    required this.user,
    required this.isNewProfile,
  });

  final UserModel user;
  final bool isNewProfile;
}

class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  User? get currentFirebaseUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserModel?> fetchUserProfile(String uid) async {
    final doc =
        await _firestore.collection(AppConfig.usersCollection).doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  Stream<UserModel?> watchUserProfile(String uid) {
    return _firestore
        .collection(AppConfig.usersCollection)
        .doc(uid)
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return UserModel.fromMap(snap.data()!, snap.id);
    });
  }

  Future<AuthSignInResult> _ensureProfileExists(
    User user, {
    String? fallbackName,
    String? fallbackEmail,
    String fallbackPhone = '',
  }) async {
    final existing = await fetchUserProfile(user.uid);
    if (existing != null) {
      return AuthSignInResult(user: existing, isNewProfile: false);
    }

    final email = (user.email?.trim().isNotEmpty ?? false)
        ? user.email!.trim()
        : (fallbackEmail?.trim() ?? '');
    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (fallbackName?.trim().isNotEmpty ?? false)
            ? fallbackName!.trim()
            : (email.contains('@') ? email.split('@').first : 'FairGo User');

    final profile = UserModel(
      uid: user.uid,
      email: email,
      name: displayName,
      phone: user.phoneNumber?.trim().isNotEmpty == true
          ? user.phoneNumber!.trim()
          : fallbackPhone.trim(),
      photoUrl: user.photoURL ?? '',
      role: UserRole.passenger,
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(user.uid)
        .set(profile.toMap(), SetOptions(merge: true));

    return AuthSignInResult(user: profile, isNewProfile: true);
  }

  Future<AuthSignInResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw Exception('Sign in failed. Please try again.');
    }
    return _ensureProfileExists(user, fallbackEmail: email);
  }

  Future<UserModel> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    String phone = '',
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw Exception('Account creation failed. Please try again.');
    }
    await user.updateDisplayName(name.trim());

    final profile = UserModel(
      uid: user.uid,
      email: user.email?.trim().isNotEmpty == true
          ? user.email!.trim()
          : email.trim(),
      name: name.trim(),
      phone: phone.trim(),
      photoUrl: user.photoURL ?? '',
      role: UserRole.passenger,
      createdAt: DateTime.now(),
    );

    // Explicitly await Firestore write so any permission/rules failure surfaces immediately.
    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(user.uid)
        .set(profile.toMap());
    return profile;
  }

  Future<AuthSignInResult> signInWithGoogle() async {
    UserCredential cred;
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      cred = await _auth.signInWithPopup(provider);
    } else {
      final googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();
      final account = await googleSignIn.authenticate();
      final googleAuth = account.authentication;
      final oauthCred = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      cred = await _auth.signInWithCredential(oauthCred);
    }

    final user = cred.user;
    if (user == null) {
      throw Exception('Google sign-in failed.');
    }
    return _ensureProfileExists(user, fallbackName: 'FairGo User');
  }

  Future<void> updateUserProfile(UserModel profile) async {
    final data = profile.toMap();
    // Never overwrite immutable createdAt when updating an existing profile.
    data.remove('createdAt');
    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(profile.uid)
        .set(data, SetOptions(merge: true));
  }

  Future<String> uploadProfilePhoto({
    required String uid,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    final ref = _storage.ref().child('users/$uid/profile.jpg');
    final metadata = SettableMetadata(contentType: contentType);
    await ref.putData(bytes, metadata);
    return ref.getDownloadURL();
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
