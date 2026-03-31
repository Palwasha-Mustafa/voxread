import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/assignment_model.dart';
import '../../services/assignment_service.dart';
import '../../widgets/voice_fab.dart';
import '../../widgets/custom_button.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  String? _selectedAssignmentId;
  String  _selectedAssignmentTitle = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      _selectedAssignmentId    = args['assignmentId'];
      _selectedAssignmentTitle = args['title'] ?? '';
    }
  }

  // ─── Voice Handler ──────────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('back')) Navigator.pop(context);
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
        title: const Text('Student Feedback',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _selectedAssignmentId != null
          ? _buildSubmissionsList(_selectedAssignmentId!)
          : _buildAssignmentPicker(),
    );
  }

  // ─── Assignment Picker ───────────────────────────────────────────────────────
  Widget _buildAssignmentPicker() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('assignments')
          .where('teacherUid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: purple));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.assignment_outlined,
                  color: textSub.withOpacity(0.3), size: 72),
              const SizedBox(height: 16),
              const Text('No assignments yet',
                  style: TextStyle(color: textSub, fontSize: 15)),
            ]),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Select Assignment to view submissions',
                  style: TextStyle(color: textSub, fontSize: 13)),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d    = docs[i];
                  final data = d.data() as Map<String, dynamic>;
                  final subCount =
                      (data['submittedBy'] as List?)?.length ?? 0;
                  final due  =
                  (data['dueDate'] as Timestamp?)?.toDate();
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedAssignmentId    = d.id;
                      _selectedAssignmentTitle = data['title'] ?? '';
                    }),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: bgCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: divider)),
                      child: Row(children: [
                        Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                              color: purple.withOpacity(0.13),
                              borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.assignment_outlined,
                              color: purple, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['title'] ?? '',
                                style: const TextStyle(color: Colors.white,
                                    fontSize: 13, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 3),
                            Text(
                              '$subCount submissions  ·  Due: ${due != null ? "${due.day}/${due.month}/${due.year}" : "—"}',
                              style: const TextStyle(
                                  color: textSub, fontSize: 11),
                            ),
                          ],
                        )),
                        const Icon(Icons.chevron_right,
                            color: textSub, size: 20),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Submissions List ────────────────────────────────────────────────────────
  Widget _buildSubmissionsList(String assignmentId) {
    return Column(
      children: [
        // Back to assignment list
        GestureDetector(
          onTap: () => setState(() {
            _selectedAssignmentId    = null;
            _selectedAssignmentTitle = '';
          }),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: divider)),
            child: Row(children: [
              const Icon(Icons.arrow_back, color: purple, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_selectedAssignmentTitle,
                    style: const TextStyle(color: Colors.white, fontSize: 13,
                        fontWeight: FontWeight.w500),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ]),
          ),
        ),

        Expanded(
          child: StreamBuilder<List<SubmissionModel>>(
            stream: AssignmentService.getSubmissions(assignmentId),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(color: purple));
              }
              final submissions = snap.data ?? [];
              if (submissions.isEmpty) {
                return Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_outlined,
                            color: textSub.withOpacity(0.3), size: 64),
                        const SizedBox(height: 16),
                        const Text('No submissions yet',
                            style: TextStyle(color: textSub, fontSize: 15)),
                      ]),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: submissions.length,
                itemBuilder: (_, i) =>
                    _buildSubmissionCard(submissions[i]),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── Submission Card ─────────────────────────────────────────────────────────
  Widget _buildSubmissionCard(SubmissionModel sub) {
    final hasFeedback = sub.feedback != null && sub.feedback!.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: hasFeedback ? teal.withOpacity(0.4) : divider),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
                color: purple.withOpacity(0.13), shape: BoxShape.circle),
            child: Center(
              child: Text(sub.studentName.isNotEmpty
                  ? sub.studentName[0].toUpperCase() : 'S',
                  style: const TextStyle(color: purple,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sub.studentName,
                  style: const TextStyle(color: Colors.white, fontSize: 13,
                      fontWeight: FontWeight.w500)),
              Text(
                'Submitted: ${sub.submittedAt.day}/${sub.submittedAt.month}/${sub.submittedAt.year}',
                style: const TextStyle(color: textSub, fontSize: 11),
              ),
            ],
          )),
          if (hasFeedback)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: teal.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6)),
              child: const Text('Feedback given',
                  style: TextStyle(color: teal, fontSize: 10)),
            ),
        ]),

        // Note
        if (sub.note != null && sub.note!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: bgPrimary, borderRadius: BorderRadius.circular(8)),
            child: Text(sub.note!,
                style: const TextStyle(color: textSub, fontSize: 12,
                    height: 1.4)),
          ),
        ],

        // Attached file
        if (sub.fileUrl != null) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () async {
              final url = sub.fileUrl!;
              if (await canLaunchUrl(Uri.parse(url))) {
                await launchUrl(Uri.parse(url));
              }
            },
            child: Row(children: [
              const Icon(Icons.attach_file, color: purple, size: 16),
              const SizedBox(width: 6),
              Text(sub.fileName ?? 'View attachment',
                  style: const TextStyle(color: purple, fontSize: 12)),
            ]),
          ),
        ],

        // Existing feedback
        if (hasFeedback) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: teal.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: teal.withOpacity(0.3))),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your Feedback:',
                      style: TextStyle(color: teal, fontSize: 11,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(sub.feedback!,
                      style: const TextStyle(color: Colors.white, fontSize: 12,
                          height: 1.4)),
                ]),
          ),
        ],

        const SizedBox(height: 12),
        VoxReadButton(
          label: hasFeedback ? 'Edit Feedback' : 'Give Feedback',
          onPressed: () => _showFeedbackDialog(sub),
          height: 40,
          type: hasFeedback ? ButtonType.secondary : ButtonType.primary,
          icon: Icons.rate_review_outlined,
        ),
      ]),
    );
  }

  // ─── Feedback Dialog ─────────────────────────────────────────────────────────
  void _showFeedbackDialog(SubmissionModel sub) {
    final ctrl = TextEditingController(text: sub.feedback ?? '');
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Feedback for ${sub.studentName}',
                  style: const TextStyle(color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                maxLines: 4,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Write your feedback here...',
                  hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
                  filled: true, fillColor: bgPrimary,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: purple, width: 1.5)),
                ),
              ),
              const SizedBox(height: 16),
              VoxReadButton(
                label: 'Save Feedback',
                onPressed: saving
                    ? null
                    : () async {
                  if (ctrl.text.trim().isEmpty) return;
                  setModal(() => saving = true);
                  await AssignmentService.addFeedback(
                    assignmentId: sub.assignmentId,
                    studentUid:   sub.studentUid,
                    feedback:     ctrl.text.trim(),
                  );
                  setModal(() => saving = false);
                  if (mounted) Navigator.pop(ctx);
                },
                isLoading: saving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}