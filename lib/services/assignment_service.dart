import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/assignment_model.dart';

/// Assignment Service — Firestore se assignments manage karta hai

class AssignmentService {
  static final _firestore = FirebaseFirestore.instance;
  static final _storage   = FirebaseStorage.instance;
  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ─── Get All Assignments (Student) ───────────────────────────────────────────
  static Stream<List<AssignmentModel>> getAssignments() {
    return _firestore
        .collection('assignments')
        .orderBy('dueDate')
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => AssignmentModel.fromMap(d.id, d.data()))
        .toList());
  }

  // ─── Get Pending Assignments (not submitted by current student) ───────────────
  static Stream<List<AssignmentModel>> getPendingAssignments() {
    final uid = _uid ?? '';
    return getAssignments().map((list) =>
        list.where((a) => !a.isSubmittedBy(uid)).toList());
  }

  // ─── Submit Assignment ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> submitAssignment({
    required String assignmentId,
    required String studentName,
    File?           file,
    String?         note,
  }) async {
    final uid = _uid;
    if (uid == null) return {'success': false, 'error': 'Not logged in'};

    try {
      String? fileUrl;
      String? fileName;

      // File upload to Storage (if any)
      if (file != null) {
        fileName = file.path.split('/').last;
        final ref = _storage
            .ref()
            .child('submissions/$assignmentId/$uid/$fileName');
        await ref.putFile(file);
        fileUrl = await ref.getDownloadURL();
      }

      // Save submission
      await _firestore
          .collection('assignments')
          .doc(assignmentId)
          .collection('submissions')
          .doc(uid)
          .set({
        'assignmentId': assignmentId,
        'studentUid':   uid,
        'studentName':  studentName,
        'fileUrl':      fileUrl,
        'fileName':     fileName,
        'note':         note,
        'submittedAt':  FieldValue.serverTimestamp(),
      });

      // Mark student in submittedBy array
      await _firestore
          .collection('assignments')
          .doc(assignmentId)
          .update({
        'submittedBy': FieldValue.arrayUnion([uid]),
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ─── Teacher: Upload Assignment ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> uploadAssignment({
    required String teacherName,
    required String title,
    required String description,
    required DateTime dueDate,
    File?   file,
  }) async {
    final uid = _uid;
    if (uid == null) return {'success': false, 'error': 'Not logged in'};

    try {
      String? fileUrl;
      String? fileName;

      if (file != null) {
        fileName = file.path.split('/').last;
        final ref = _storage.ref().child('assignments/$uid/$fileName');
        await ref.putFile(file);
        fileUrl = await ref.getDownloadURL();
      }

      await _firestore.collection('assignments').add({
        'teacherUid':   uid,
        'teacherName':  teacherName,
        'title':        title,
        'description':  description,
        'dueDate':      Timestamp.fromDate(dueDate),
        'createdAt':    FieldValue.serverTimestamp(),
        'fileUrl':      fileUrl,
        'fileName':     fileName,
        'submittedBy':  [],
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ─── Get Submissions (Teacher) ───────────────────────────────────────────────
  static Stream<List<SubmissionModel>> getSubmissions(String assignmentId) {
    return _firestore
        .collection('assignments')
        .doc(assignmentId)
        .collection('submissions')
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => SubmissionModel.fromMap(d.id, d.data()))
        .toList());
  }

  // ─── Teacher: Add Feedback ───────────────────────────────────────────────────
  static Future<void> addFeedback({
    required String assignmentId,
    required String studentUid,
    required String feedback,
  }) async {
    await _firestore
        .collection('assignments')
        .doc(assignmentId)
        .collection('submissions')
        .doc(studentUid)
        .update({'feedback': feedback});
  }
}