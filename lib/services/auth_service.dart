import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  static final _auth      = FirebaseAuth.instance;
  static final _firestore = FirebaseFirestore.instance;

  // ─── Current User ───────────────────────────────────────────────────────────
  static User? get currentUser => _auth.currentUser;
  static String? get currentUid => _auth.currentUser?.uid;

  // ─── Get UserModel from Firestore ───────────────────────────────────────────
  static Future<UserModel?> getUserModel() async {
    final uid = currentUid;
    if (uid == null) return null;
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(uid, doc.data()!);
  }

  // ─── Login ──────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password.trim());

      final doc = await _firestore
          .collection('users')
          .doc(cred.user!.uid)
          .get();

      if (!doc.exists) {
        await _auth.signOut();
        return {'success': false, 'error': 'Account not found. Please sign up.'};
      }

      final user = UserModel.fromMap(cred.user!.uid, doc.data()!);

      if (user.isTeacher && !user.isApproved) {
        await _auth.signOut();
        return {'success': false, 'error': 'Teacher account under review.'};
      }

      return {'success': true, 'user': user};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'error': _authError(e.code)};
    }
  }

  // ─── Signup ─────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
    required String role,
    String? institutionName,
    String? employeeId,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password.trim());

      final userData = {
        'name':      name.trim(),
        'email':     email.trim(),
        'role':      role,
        'status':    role == 'teacher' ? 'pending' : 'approved',
        'createdAt': FieldValue.serverTimestamp(),
        if (institutionName != null) 'institutionName': institutionName.trim(),
        if (employeeId      != null) 'employeeId':      employeeId.trim(),
      };

      await _firestore
          .collection('users')
          .doc(cred.user!.uid)
          .set(userData);

      return {'success': true, 'role': role};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'error': _authError(e.code)};
    }
  }

  // ─── Logout ─────────────────────────────────────────────────────────────────
  static Future<void> logout() async {
    await _auth.signOut();
  }

  // ─── Error Messages ─────────────────────────────────────────────────────────
  static String _authError(String code) {
    switch (code) {
      case 'user-not-found':      return 'No account found. Please sign up.';
      case 'wrong-password':
      case 'invalid-credential':  return 'Incorrect password. Try again.';
      case 'invalid-email':       return 'Invalid email format.';
      case 'email-already-in-use':return 'Email already registered.';
      case 'weak-password':       return 'Password must be 6+ characters.';
      case 'too-many-requests':   return 'Too many attempts. Try later.';
      default:                    return 'Something went wrong. Try again.';
    }
  }
}