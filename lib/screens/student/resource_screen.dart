import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/resource_service.dart';
import '../../widgets/voice_fab.dart';
import '../../widgets/custom_button.dart';

class ResourceScreen extends StatefulWidget {
  const ResourceScreen({super.key});

  @override
  State<ResourceScreen> createState() => _ResourceScreenState();
}

class _ResourceScreenState extends State<ResourceScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  String _userName = '';
  String? _uid;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _uid = uid;
    final doc = await FirebaseFirestore.instance
        .collection('users').doc(uid).get();
    if (doc.exists) setState(() => _userName = doc['name'] ?? 'Student');
  }

  // ─── Voice Handler ──────────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('upload') || cmd.contains('share')) {
      _showUploadDialog();
    } else if (cmd.contains('back')) {
      Navigator.pop(context);
    }
  }

  // ─── Upload Dialog ───────────────────────────────────────────────────────────
  void _showUploadDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl  = TextEditingController();
    File? file;
    String fileName = '';
    bool uploading = false;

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
              const Text('Share Resource',
                  style: TextStyle(color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Resource Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Description (optional)'),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () async {
                  final res = await FilePicker.platform.pickFiles();
                  if (res != null) {
                    setModal(() {
                      file     = File(res.files.single.path!);
                      fileName = res.files.single.name;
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
                    const Icon(Icons.attach_file, color: purple),
                    const SizedBox(width: 10),
                    Text(fileName.isEmpty ? 'Select File' : fileName,
                        style: TextStyle(
                            color: fileName.isEmpty ? textSub : Colors.white,
                            fontSize: 13)),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              VoxReadButton(
                label: 'Share',
                onPressed: file == null || uploading
                    ? null
                    : () async {
                  setModal(() => uploading = true);
                  await ResourceService.uploadResource(
                    file:         file!,
                    uploaderName: _userName,
                    title:        titleCtrl.text.trim(),
                    description:  descCtrl.text.trim(),
                  );
                  setModal(() => uploading = false);
                  if (mounted) Navigator.pop(ctx);
                },
                isLoading: uploading,
                icon: Icons.share_outlined,
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
    filled: true, fillColor: bgPrimary,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: purple, width: 1.5)),
  );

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
        title: const Text('Resources',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_outlined, color: purple),
            onPressed: _showUploadDialog,
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: ResourceService.getResources(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: purple));
          }
          final resources = snap.data ?? [];
          if (resources.isEmpty) {
            return Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.folder_open_outlined,
                        color: textSub.withOpacity(0.3), size: 72),
                    const SizedBox(height: 16),
                    const Text('No resources shared yet',
                        style: TextStyle(color: textSub, fontSize: 15)),
                    const SizedBox(height: 8),
                    Text('Say "share" or tap + to upload',
                        style: TextStyle(
                            color: textSub.withOpacity(0.6), fontSize: 13)),
                  ]),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: resources.length,
            itemBuilder: (_, i) => _buildResourceCard(resources[i]),
          );
        },
      ),
    );
  }

  Widget _buildResourceCard(Map<String, dynamic> r) {
    final isOwner = r['uploaderUid'] == _uid;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: divider),
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
              color: teal.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.insert_drive_file_outlined,
              color: teal, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r['title'] ?? '',
                style: const TextStyle(color: Colors.white, fontSize: 13,
                    fontWeight: FontWeight.w500)),
            if ((r['description'] ?? '').isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(r['description'],
                  style: const TextStyle(color: textSub, fontSize: 11),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 3),
            Text('By ${r['uploaderName'] ?? ''}',
                style: const TextStyle(color: textSub, fontSize: 11)),
          ]),
        ),
        const SizedBox(width: 10),
        Column(children: [
          GestureDetector(
            onTap: () async {
              final url = r['fileUrl'];
              if (url != null && await canLaunchUrl(Uri.parse(url))) {
                await launchUrl(Uri.parse(url));
              }
            },
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                  color: purple.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.download_outlined,
                  color: purple, size: 18),
            ),
          ),
          if (isOwner) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => ResourceService.deleteResource(
                  r['id'], r['fileName'] ?? ''),
              child: const Icon(Icons.delete_outline, color: coral, size: 18),
            ),
          ],
        ]),
      ]),
    );
  }
}