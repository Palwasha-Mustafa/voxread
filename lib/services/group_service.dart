import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/group_model.dart';

/// Group Service — Study groups Firestore se manage karta hai

class GroupService {
  static final _firestore = FirebaseFirestore.instance;
  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ─── Get All Active Groups ───────────────────────────────────────────────────
  static Stream<List<GroupModel>> getAllGroups() {
    return _firestore
        .collection('groups')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => GroupModel.fromMap(d.id, d.data()))
        .toList());
  }

  // ─── Get My Groups ───────────────────────────────────────────────────────────
  static Stream<List<GroupModel>> getMyGroups() {
    final uid = _uid ?? '';
    return _firestore
        .collection('groups')
        .where('members', arrayContains: uid)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => GroupModel.fromMap(d.id, d.data()))
        .toList());
  }

  // ─── Create Group ────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createGroup({
    required String name,
    required String creatorName,
  }) async {
    final uid = _uid;
    if (uid == null) return {'success': false, 'error': 'Not logged in'};

    try {
      await _firestore.collection('groups').add({
        'name':          name,
        'createdBy':     uid,
        'createdByName': creatorName,
        'members':       [uid],
        'sharedFileIds': [],
        'createdAt':     FieldValue.serverTimestamp(),
        'isActive':      true,
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ─── Join Group ──────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> joinGroup(String groupId) async {
    final uid = _uid;
    if (uid == null) return {'success': false, 'error': 'Not logged in'};

    try {
      await _firestore.collection('groups').doc(groupId).update({
        'members': FieldValue.arrayUnion([uid]),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ─── Leave Group ─────────────────────────────────────────────────────────────
  static Future<void> leaveGroup(String groupId) async {
    final uid = _uid;
    if (uid == null) return;
    await _firestore.collection('groups').doc(groupId).update({
      'members': FieldValue.arrayRemove([uid]),
    });
  }

  // ─── Get Messages ────────────────────────────────────────────────────────────
  static Stream<List<GroupMessageModel>> getMessages(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => GroupMessageModel.fromMap(d.id, d.data()))
        .toList());
  }

  // ─── Send Message ────────────────────────────────────────────────────────────
  static Future<void> sendMessage({
    required String groupId,
    required String senderName,
    required String message,
  }) async {
    final uid = _uid;
    if (uid == null || message.trim().isEmpty) return;
    await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .add({
      'groupId':    groupId,
      'senderUid':  uid,
      'senderName': senderName,
      'message':    message.trim(),
      'sentAt':     FieldValue.serverTimestamp(),
    });
  }

  // ─── Share File in Group ─────────────────────────────────────────────────────
  static Future<void> shareFile(String groupId, String fileId) async {
    await _firestore.collection('groups').doc(groupId).update({
      'sharedFileIds': FieldValue.arrayUnion([fileId]),
    });
  }
}