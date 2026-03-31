import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Resource Service — Shared resources (files) manage karta hai
/// Teacher aur Student dono share kar sakte hain

class ResourceService {
  static final _firestore = FirebaseFirestore.instance;
  static final _storage   = FirebaseStorage.instance;
  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ─── Get All Resources ───────────────────────────────────────────────────────
  static Stream<List<Map<String, dynamic>>> getResources() {
    return _firestore
        .collection('resources')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => {'id': d.id, ...d.data()})
        .toList());
  }

  // ─── Upload Resource ─────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> uploadResource({
    required File   file,
    required String uploaderName,
    required String title,
    String?         description,
  }) async {
    final uid = _uid;
    if (uid == null) return {'success': false, 'error': 'Not logged in'};

    try {
      final fileName = file.path.split('/').last;
      final ref = _storage.ref().child('resources/$uid/$fileName');
      await ref.putFile(file);
      final fileUrl = await ref.getDownloadURL();

      await _firestore.collection('resources').add({
        'uploaderUid':  uid,
        'uploaderName': uploaderName,
        'title':        title,
        'description':  description ?? '',
        'fileName':     fileName,
        'fileUrl':      fileUrl,
        'uploadedAt':   FieldValue.serverTimestamp(),
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ─── Delete Resource ─────────────────────────────────────────────────────────
  static Future<void> deleteResource(String resourceId, String fileName) async {
    final uid = _uid;
    if (uid == null) return;

    // Delete from Storage
    try {
      await _storage.ref().child('resources/$uid/$fileName').delete();
    } catch (_) {}

    // Delete from Firestore
    await _firestore.collection('resources').doc(resourceId).delete();
  }
}