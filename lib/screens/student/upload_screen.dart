import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../models/file_model.dart';
import '../../services/ocr_service.dart';
import '../../services/database_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/voice_fab.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  File?   _selectedFile;
  String  _fileName     = '';
  String  _fileType     = '';
  bool    _isUploading  = false;
  String  _statusMsg    = '';
  double  _uploadProgress = 0.0;

  final ImagePicker _imagePicker = ImagePicker();

  // ─── Voice Command Handler ──────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();

    if (cmd.contains('pdf') || cmd.contains('file')) {
      _pickPdf();
    } else if (cmd.contains('camera') || cmd.contains('photo')) {
      _pickFromCamera();
    } else if (cmd.contains('gallery') || cmd.contains('image')) {
      _pickFromGallery();
    } else if (cmd.contains('upload') || cmd.contains('send')) {
      if (_selectedFile != null) _uploadFile();
    } else if (cmd.contains('cancel') || cmd.contains('remove')) {
      setState(() { _selectedFile = null; _fileName = ''; _fileType = ''; });
    } else if (cmd.contains('back') || cmd.contains('home')) {
      Navigator.pop(context);
    } else {
      _showSnack('Try: "pick PDF", "camera", "gallery", or "upload"', purple);
    }
  }

  // ─── File Pickers ───────────────────────────────────────────────────────────
  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _selectedFile = File(result.files.single.path!);
        _fileName     = result.files.single.name;
        _fileType     = 'pdf';
        _statusMsg    = '';
      });
    }
  }

  Future<void> _pickFromCamera() async {
    final picked = await _imagePicker.pickImage(
        source: ImageSource.camera, imageQuality: 85);
    if (picked != null) {
      setState(() {
        _selectedFile = File(picked.path);
        _fileName     = picked.name;
        _fileType     = 'image';
        _statusMsg    = '';
      });
    }
  }

  Future<void> _pickFromGallery() async {
    final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      setState(() {
        _selectedFile = File(picked.path);
        _fileName     = picked.name;
        _fileType     = 'image';
        _statusMsg    = '';
      });
    }
  }

  // ─── Upload ─────────────────────────────────────────────────────────────────
  Future<void> _uploadFile() async {
    if (_selectedFile == null) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() { _isUploading = true; _uploadProgress = 0.0; });

    try {
      // Step 1: OCR
      _setStatus('Extracting text...');
      String extractedText = '';
      if (_fileType == 'image') {
        extractedText = await OcrService.extractFromImage(_selectedFile!);
      } else {
        // PDF — basic text extract (single page for now)
        extractedText = 'PDF uploaded. Text extraction in progress...';
      }
      setState(() => _uploadProgress = 0.3);

      // Step 2: Upload to Firebase Storage
      _setStatus('Uploading file...');
      final fileId  = const Uuid().v4();
      final ref     = FirebaseStorage.instance
          .ref()
          .child('uploads/$uid/$fileId/$_fileName');
      final task    = ref.putFile(_selectedFile!);

      task.snapshotEvents.listen((snap) {
        final progress =
            snap.bytesTransferred / (snap.totalBytes == 0 ? 1 : snap.totalBytes);
        setState(() => _uploadProgress = 0.3 + (progress * 0.4));
      });

      await task;
      final fileUrl = await ref.getDownloadURL();
      setState(() => _uploadProgress = 0.7);

      // Step 3: Save to Firestore
      _setStatus('Saving...');
      await FirebaseFirestore.instance
          .collection('files')
          .doc(fileId)
          .set({
        'id':            fileId,
        'uid':           uid,
        'fileName':      _fileName,
        'fileType':      _fileType,
        'fileUrl':       fileUrl,
        'extractedText': extractedText,
        'totalPages':    1,
        'lastPage':      1,
        'progress':      0.0,
        'uploadedAt':    FieldValue.serverTimestamp(),
      });

      // Step 4: Save to SQLite (offline)
      final fileModel = FileModel(
        id:            fileId,
        uid:           uid,
        fileName:      _fileName,
        fileType:      _fileType,
        fileUrl:       fileUrl,
        localPath:     _selectedFile!.path,
        extractedText: extractedText,
        uploadedAt:    DateTime.now(),
      );
      await DatabaseService.saveFile(fileModel);
      setState(() => _uploadProgress = 1.0);

      _setStatus('Upload successful!');
      setState(() => _isUploading = false);

      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/reader',
            arguments: fileModel);
      }
    } catch (e) {
      setState(() { _isUploading = false; _statusMsg = 'Upload failed. Try again.'; });
    }
  }

  void _setStatus(String msg) => setState(() => _statusMsg = msg);

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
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
        title: const Text('Upload File',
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
                color: purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: purple.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.mic, color: purple, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Say "pick PDF", "camera", "gallery", or "upload"',
                    style: TextStyle(color: purple.withOpacity(0.85), fontSize: 13),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 28),

            // ── Upload Options ─────────────────────────────────────────────
            const Text('Choose Source',
                style: TextStyle(color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),

            Row(children: [
              Expanded(child: _buildSourceCard(
                icon: Icons.picture_as_pdf_rounded,
                label: 'Pick PDF',
                color: coral,
                onTap: _pickPdf,
              )),
              const SizedBox(width: 12),
              Expanded(child: _buildSourceCard(
                icon: Icons.camera_alt_outlined,
                label: 'Camera',
                color: teal,
                onTap: _pickFromCamera,
              )),
              const SizedBox(width: 12),
              Expanded(child: _buildSourceCard(
                icon: Icons.photo_library_outlined,
                label: 'Gallery',
                color: purple,
                onTap: _pickFromGallery,
              )),
            ]),
            const SizedBox(height: 28),

            // ── Selected File Preview ──────────────────────────────────────
            if (_selectedFile != null) ...[
              const Text('Selected File',
                  style: TextStyle(color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: divider),
                ),
                child: Row(children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: (_fileType == 'pdf' ? coral : teal).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _fileType == 'pdf'
                          ? Icons.picture_as_pdf_rounded
                          : Icons.image_outlined,
                      color: _fileType == 'pdf' ? coral : teal,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_fileName,
                            style: const TextStyle(color: Colors.white,
                                fontSize: 13, fontWeight: FontWeight.w500),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text(_fileType.toUpperCase(),
                            style: const TextStyle(color: textSub, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: textSub, size: 20),
                    onPressed: () => setState(() {
                      _selectedFile = null; _fileName = ''; _fileType = '';
                    }),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
            ],

            // ── Upload Progress ────────────────────────────────────────────
            if (_isUploading) ...[
              Text(_statusMsg,
                  style: const TextStyle(color: textSub, fontSize: 13)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _uploadProgress,
                  backgroundColor: divider,
                  valueColor: const AlwaysStoppedAnimation<Color>(purple),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (_statusMsg.isNotEmpty && !_isUploading)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_statusMsg,
                    style: TextStyle(
                        color: _statusMsg.contains('success') ? teal : coral,
                        fontSize: 13)),
              ),

            // ── Upload Button ──────────────────────────────────────────────
            if (_selectedFile != null)
              VoxReadButton(
                label: 'Upload & Start Reading',
                onPressed: _isUploading ? null : _uploadFile,
                isLoading: _isUploading,
                icon: Icons.upload_rounded,
              ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: divider),
        ),
        child: Column(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(color: Colors.white, fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ]),
      ),
    );
  }
}