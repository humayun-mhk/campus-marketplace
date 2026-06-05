// lib/services/auth_service.dart

import 'package:flutter/foundation.dart';   // ← add this
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // Register (regular user – never admin)
  Future<String?> register({
    required String name,
    required String studentId,
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final UserModel user = UserModel(
        uid: result.user!.uid,
        name: name.trim(),
        email: email.trim(),
        studentId: studentId.trim(),
        isAdmin: false,
        isBanned: false,
      );

      await _firestore.collection('users').doc(result.user!.uid).set(user.toMap());
      return null;
    } on FirebaseAuthException catch (e) {
      return _friendlyError(e.code);
    } catch (e) {
      return e.toString();
    }
  }

  // Login – checks if user is banned
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userDoc = await _firestore.collection('users').doc(result.user!.uid).get();
      if (userDoc.exists && (userDoc.data()?['isBanned'] == true)) {
        await _auth.signOut();
        return 'Your account has been banned. Please contact support.';
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return _friendlyError(e.code);
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data()!, uid);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Admin: check if current user is admin
  Future<bool> isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final profile = await getUserProfile(user.uid);
    return profile?.isAdmin ?? false;
  }

  // Admin: ban/unban a user
  Future<void> setUserBanStatus(String userId, bool isBanned) async {
    await _firestore.collection('users').doc(userId).update({'isBanned': isBanned});
  }

  // Optional: create a default admin (run once)
  Future<void> createDefaultAdminIfNeeded() async {
    const adminEmail = 'admin@campus.com';
    const adminPassword = 'Admin123!';
    final snapshot = await _firestore.collection('users').where('isAdmin', isEqualTo: true).limit(1).get();
    if (snapshot.docs.isNotEmpty) return;

    try {
      final userCred = await _auth.createUserWithEmailAndPassword(
        email: adminEmail,
        password: adminPassword,
      );
      await _firestore.collection('users').doc(userCred.user!.uid).set({
        'name': 'Admin',
        'email': adminEmail,
        'studentId': 'ADMIN001',
        'isAdmin': true,
        'isBanned': false,
      });
      debugPrint('✅ Default admin created: $adminEmail / $adminPassword');
    } catch (e) {
      debugPrint('Admin creation skipped or error: $e');
    }
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      default:
        return 'Firebase error: $code';
    }
  }
}