import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';
import '../domain/user_model.dart';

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

  Future<UserModel> signInWithEmail({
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
    final existing = await fetchUserProfile(user.uid);
    if (existing != null) return existing;

    final created = UserModel(
      uid: user.uid,
      email: user.email ?? email.trim(),
      name: user.displayName ?? email.split('@').first,
      photoUrl: user.photoURL ?? '',
    );
    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(user.uid)
        .set(created.toMap(), SetOptions(merge: true));
    return created;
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
      email: user.email ?? email.trim(),
      name: name.trim(),
      phone: phone.trim(),
      photoUrl: user.photoURL ?? '',
      createdAt: DateTime.now(),
    );
    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(user.uid)
        .set(profile.toMap());
    return profile;
  }

  Future<UserModel> signInWithGoogle() async {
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
    final existing = await fetchUserProfile(user.uid);
    if (existing != null) return existing;

    final profile = UserModel(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? 'FairGo User',
      phone: user.phoneNumber ?? '',
      photoUrl: user.photoURL ?? '',
      createdAt: DateTime.now(),
    );
    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(user.uid)
        .set(profile.toMap(), SetOptions(merge: true));
    return profile;
  }

  Future<void> updateUserProfile(UserModel profile) async {
    await _firestore
        .collection(AppConfig.usersCollection)
        .doc(profile.uid)
        .set(profile.toMap(), SetOptions(merge: true));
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
