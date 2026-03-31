import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/assignment_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/voice_fab.dart';

class AssignmentUploadScreen extends StatefulWidget {
  const AssignmentUploadScreen({super.key});

  @override
  State<AssignmentUploadScreen> createState() =>
      _AssignmentUploadScreenState();
}

class _AssignmentUploadScreenState extends State<AssignmentUploadScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();

  DateTime? _dueDate;
  File?     _attachedFile;
  String    _attachedFileName = '';
  bool      _isUploading      = false;
  String    _teacherName      = '';

  @override
  void initState() {
    super.initState();
    _loadTeacher();
  }

  Future<void> _loadTeacher() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users').doc(uid).get();
    if (doc.exists) setState(() => _teacherName = doc['name'] ?? 'Teacher');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // ─── Voice Handler ──────────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('attach') || cmd.contains('file')) {
      _pickFile();
    } else if (cmd.contains('upload') || cmd.contains('submit') ||
        cmd.contains('send')) {
      _uploadAssignment();
    } else if (cmd.contains('back')) {
      Navigator.pop(context);
    } else {
      // Fill title by voice
      if (_titleCtrl.text.isEmpty) {
        setState(() => _titleCtrl.text = words);
      } else {
        setState(() => _descCtrl.text = words);
      }
    }
  }

  // ─── Pick File ───────────────────────────────────────────────────────────────
  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.single.path != null) {
      setState(() {
        _attachedFile     = File(result.files.single.path!);
        _attachedFileName = result.files.single.name;
      });
    }
  }

  // ─── Pick Due Date ───────────────────────────────────────────────────────────
  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: purple, surface: bgCard, onSurface: Colors.white),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  // ─── Upload ─────────────────────────────────────────────────────────────────
  Future<void> _uploadAssignment() async {
    if (_titleCtrl.text.trim().isEmpty) {
      _showSnack('Please enter assignment title', coral);
      return;
    }
    if (_dueDate == null) {
      _showSnack('Please select a due date', coral);
      return;
    }

    setState(() => _isUploading = true);
    final result = await AssignmentService.uploadAssignment(
      teacherName: _teacherName,
      title:       _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      dueDate:     _dueDate!,
      file:        _attachedFile,
    );
    setState(() => _isUploading = false);

    if (result['success'] == true) {
      _showSnack('Assignment uploaded successfully!', teal);
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.pop(context);
    } else {
      _showSnack(result['error'] ?? 'Upload failed', coral);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  String _formatDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year}';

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
        title: const Text('Upload Assignment',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Voice hint
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: purple.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: purple.withOpacity(0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.mic, color: purple, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Say title, description, "attach file", or "upload"',
                    style: TextStyle(
                        color: purple.withOpacity(0.85), fontSize: 12),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 24),

            // Title
            _buildLabel('Assignment Title *'),
            const SizedBox(height: 8),
            _buildTextField(_titleCtrl, 'e.g. Chapter 5 Summary',
                Icons.title_outlined),
            const SizedBox(height: 16),

            // Description
            _buildLabel('Description'),
            const SizedBox(height: 8),
            TextField(
              controller: _descCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco(
                  'Write assignment details here...', Icons.description_outlined),
            ),
            const SizedBox(height: 16),

            // Due Date
            _buildLabel('Due Date *'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickDueDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 16),
                decoration: BoxDecoration(
                    color: bgCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: divider)),
                child: Row(children: [
                  const Icon(Icons.calendar_today_outlined,
                      color: purple, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _dueDate != null
                        ? _formatDate(_dueDate!)
                        : 'Select due date',
                    style: TextStyle(
                        color: _dueDate != null ? Colors.white : textSub,
                        fontSize: 14),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),

            // Attach File
            _buildLabel('Attachment (Optional)'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: bgCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _attachedFile != null
                            ? teal.withOpacity(0.4) : divider)),
                child: Row(children: [
                  Icon(Icons.attach_file,
                      color: _attachedFile != null ? teal : purple, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _attachedFileName.isEmpty
                          ? 'Attach PDF / Document'
                          : _attachedFileName,
                      style: TextStyle(
                          color: _attachedFileName.isEmpty
                              ? textSub : Colors.white,
                          fontSize: 13),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_attachedFile != null)
                    GestureDetector(
                      onTap: () => setState(() {
                        _attachedFile = null;
                        _attachedFileName = '';
                      }),
                      child: const Icon(Icons.close, color: coral, size: 18),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 28),

            // Upload Button
            VoxReadButton(
              label: 'Upload Assignment',
              onPressed: _isUploading ? null : _uploadAssignment,
              isLoading: _isUploading,
              icon: Icons.upload_rounded,
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Text(text,
      style: const TextStyle(color: textSub, fontSize: 14,
          fontWeight: FontWeight.w500));

  Widget _buildTextField(
      TextEditingController ctrl, String hint, IconData icon) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDeco(hint, icon),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
    prefixIcon: Icon(icon, color: purple),
    filled: true, fillColor: bgCard,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: purple, width: 1.5)),
  );
}