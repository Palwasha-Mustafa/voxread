import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../models/note_model.dart';
import '../../services/database_service.dart';
import '../../widgets/voice_fab.dart';
import '../../widgets/custom_button.dart';

class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key});

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  List<NoteModel> _notes   = [];
  bool            _isLoading = true;
  String?         _linkedFileId;
  int?            _linkedPage;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      _linkedFileId = args['fileId'];
      _linkedPage   = args['page'];
    }
  }

  Future<void> _loadNotes() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) { setState(() => _isLoading = false); return; }
    final notes = await DatabaseService.getNotes(uid);
    setState(() { _notes = notes; _isLoading = false; });
  }

  // ─── Voice Command Handler ──────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('new') || cmd.contains('add') || cmd.contains('create')) {
      _showNoteDialog();
    } else if (cmd.contains('back') || cmd.contains('home')) {
      Navigator.pop(context);
    } else {
      // treat as note content — open dialog with pre-filled content
      _showNoteDialog(prefilledContent: words);
    }
  }

  // ─── Add / Edit Note Dialog ──────────────────────────────────────────────────
  void _showNoteDialog({NoteModel? existing, String? prefilledContent}) {
    final titleCtrl   = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(
        text: existing?.content ?? prefilledContent ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(existing != null ? 'Edit Note' : 'New Note',
                style: const TextStyle(color: Colors.white, fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: titleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentCtrl,
              maxLines: 5,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Write your note here...'),
            ),
            const SizedBox(height: 16),
            VoxReadButton(
              label: existing != null ? 'Update Note' : 'Save Note',
              onPressed: () async {
                await _saveNote(
                  existing:  existing,
                  title:     titleCtrl.text.trim(),
                  content:   contentCtrl.text.trim(),
                );
                if (mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveNote({
    NoteModel? existing,
    required String title,
    required String content,
  }) async {
    if (title.isEmpty && content.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final now = DateTime.now();
    if (existing != null) {
      final updated = existing.copyWith(
          title: title.isEmpty ? 'Untitled' : title, content: content);
      await DatabaseService.updateNote(updated);
    } else {
      final note = NoteModel(
        id:        const Uuid().v4(),
        uid:       uid,
        title:     title.isEmpty ? 'Untitled' : title,
        content:   content,
        fileId:    _linkedFileId,
        linkedPage: _linkedPage,
        createdAt: now,
        updatedAt: now,
      );
      await DatabaseService.saveNote(note);
    }
    await _loadNotes();
  }

  Future<void> _deleteNote(NoteModel note) async {
    await DatabaseService.deleteNote(note.id);
    await _loadNotes();
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
    filled: true,
    fillColor: const Color(0xFF1A1A2E),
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
        title: const Text('My Notebook',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: purple),
            onPressed: () => _showNoteDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: purple))
          : Column(
        children: [
          // Voice hint
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: purple.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: purple.withOpacity(0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.mic, color: purple, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Say "new note" or speak your note directly',
                    style: TextStyle(
                        color: purple.withOpacity(0.8), fontSize: 11),
                  ),
                ),
              ]),
            ),
          ),

          // Notes list
          Expanded(
            child: _notes.isEmpty
                ? _buildEmpty()
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _notes.length,
              itemBuilder: (_, i) => _buildNoteCard(_notes[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(NoteModel note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(note.title,
                    style: const TextStyle(color: Colors.white,
                        fontSize: 14, fontWeight: FontWeight.bold)),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: textSub, size: 18),
                onPressed: () => _showNoteDialog(existing: note),
                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: coral, size: 18),
                onPressed: () => _deleteNote(note),
                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(note.content,
              style: const TextStyle(color: textSub, fontSize: 13, height: 1.5),
              maxLines: 3, overflow: TextOverflow.ellipsis),
          if (note.linkedFileName != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.link, color: purple, size: 13),
              const SizedBox(width: 4),
              Text('${note.linkedFileName} — Page ${note.linkedPage}',
                  style: const TextStyle(color: purple, fontSize: 11)),
            ]),
          ],
          const SizedBox(height: 8),
          Text(
            _formatDate(note.updatedAt),
            style: const TextStyle(color: Color(0xFF3A3A5C), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.note_alt_outlined,
            color: textSub.withOpacity(0.3), size: 72),
        const SizedBox(height: 16),
        const Text('No notes yet',
            style: TextStyle(color: textSub, fontSize: 16)),
        const SizedBox(height: 8),
        Text('Tap + or say "new note" to add',
            style: TextStyle(color: textSub.withOpacity(0.6), fontSize: 13)),
      ]),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}