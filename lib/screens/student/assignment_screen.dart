import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/assignment_model.dart';
import '../../services/assignment_service.dart';
import '../../widgets/voice_fab.dart';
import '../../widgets/custom_button.dart';

class AssignmentScreen extends StatefulWidget {
  const AssignmentScreen({super.key});

  @override
  State<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends State<AssignmentScreen>
    with SingleTickerProviderStateMixin {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  late TabController _tabController;
  String? _uid;
  String  _studentName = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _uid = uid;
    final doc = await FirebaseFirestore.instance
        .collection('users').doc(uid).get();
    if (doc.exists) {
      setState(() => _studentName = doc['name'] ?? 'Student');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ─── Voice Command Handler ──────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('pending') || cmd.contains('todo')) {
      _tabController.animateTo(0);
    } else if (cmd.contains('submitted') || cmd.contains('done')) {
      _tabController.animateTo(1);
    } else if (cmd.contains('back')) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPrimary,
      floatingActionButton: VoiceFAB(onResult: _handleVoiceCommand),
      appBar: AppBar(
        backgroundColor: bgPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Assignments',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: purple,
          labelColor: purple,
          unselectedLabelColor: textSub,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Submitted'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPendingList(),
          _buildSubmittedList(),
        ],
      ),
    );
  }

  // ─── Pending ────────────────────────────────────────────────────────────────
  Widget _buildPendingList() {
    if (_uid == null) return const SizedBox();
    return StreamBuilder<List<AssignmentModel>>(
      stream: AssignmentService.getPendingAssignments(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: purple));
        }
        final assignments = snap.data ?? [];
        if (assignments.isEmpty) {
          return _buildEmpty('No pending assignments', Icons.assignment_turned_in_outlined);
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: assignments.length,
          itemBuilder: (_, i) => _buildAssignmentCard(assignments[i], false),
        );
      },
    );
  }

  // ─── Submitted ──────────────────────────────────────────────────────────────
  Widget _buildSubmittedList() {
    return StreamBuilder<List<AssignmentModel>>(
      stream: AssignmentService.getAssignments(),
      builder: (ctx, snap) {
        final all = snap.data ?? [];
        final submitted = _uid != null
            ? all.where((a) => a.isSubmittedBy(_uid!)).toList()
            : <AssignmentModel>[];
        if (submitted.isEmpty) {
          return _buildEmpty('No submissions yet', Icons.upload_file_outlined);
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: submitted.length,
          itemBuilder: (_, i) => _buildAssignmentCard(submitted[i], true),
        );
      },
    );
  }

  // ─── Assignment Card ─────────────────────────────────────────────────────────
  Widget _buildAssignmentCard(AssignmentModel a, bool submitted) {
    final isOverdue = a.isOverdue && !submitted;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isOverdue
                ? coral.withOpacity(0.5)
                : submitted
                ? teal.withOpacity(0.4)
                : divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: submitted
                    ? teal.withOpacity(0.15)
                    : isOverdue
                    ? coral.withOpacity(0.15)
                    : purple.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                submitted ? 'Submitted' : isOverdue ? 'Overdue' : 'Pending',
                style: TextStyle(
                  color: submitted ? teal : isOverdue ? coral : purple,
                  fontSize: 11, fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Spacer(),
            Text('Due: ${a.dueDateFormatted}',
                style: TextStyle(
                    color: isOverdue ? coral : textSub, fontSize: 11)),
          ]),
          const SizedBox(height: 10),
          Text(a.title,
              style: const TextStyle(color: Colors.white, fontSize: 15,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(a.description,
              style: const TextStyle(color: textSub, fontSize: 13, height: 1.4),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          Text('By: ${a.teacherName}',
              style: const TextStyle(color: textSub, fontSize: 11)),
          if (!submitted) ...[
            const SizedBox(height: 14),
            VoxReadButton(
              label: 'Submit Assignment',
              onPressed: () => _showSubmitDialog(a),
              height: 44,
              icon: Icons.upload_rounded,
            ),
          ],
        ],
      ),
    );
  }

  // ─── Submit Dialog ───────────────────────────────────────────────────────────
  void _showSubmitDialog(AssignmentModel assignment) {
    final noteCtrl = TextEditingController();
    File? selectedFile;
    String selectedFileName = '';
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Submit: ${assignment.title}',
                  style: const TextStyle(color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // Attach file
              GestureDetector(
                onTap: () async {
                  final res = await FilePicker.platform.pickFiles();
                  if (res != null) {
                    setModalState(() {
                      selectedFile     = File(res.files.single.path!);
                      selectedFileName = res.files.single.name;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bgPrimary,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: divider),
                  ),
                  child: Row(children: [
                    const Icon(Icons.attach_file, color: purple, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      selectedFileName.isEmpty
                          ? 'Attach File (Optional)'
                          : selectedFileName,
                      style: TextStyle(
                          color: selectedFileName.isEmpty ? textSub : Colors.white,
                          fontSize: 13),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Add a note (optional)',
                  hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
                  filled: true, fillColor: bgPrimary,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: purple, width: 1.5)),
                ),
              ),
              const SizedBox(height: 16),

              VoxReadButton(
                label: 'Submit',
                onPressed: isSubmitting
                    ? null
                    : () async {
                  setModalState(() => isSubmitting = true);
                  final result = await AssignmentService.submitAssignment(
                    assignmentId: assignment.id,
                    studentName:  _studentName,
                    file:         selectedFile,
                    note:         noteCtrl.text.trim(),
                  );
                  setModalState(() => isSubmitting = false);
                  if (mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(result['success']
                          ? 'Assignment submitted!'
                          : result['error'] ?? 'Failed'),
                      backgroundColor:
                      result['success'] ? teal : coral,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ));
                  }
                },
                isLoading: isSubmitting,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(String msg, IconData icon) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: textSub.withOpacity(0.3), size: 72),
        const SizedBox(height: 16),
        Text(msg, style: const TextStyle(color: textSub, fontSize: 15)),
      ]),
    );
  }
}