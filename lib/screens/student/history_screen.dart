import 'package:flutter/material.dart';
import '../../models/file_model.dart';
import '../../services/history_service.dart';
import '../../widgets/voice_fab.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  List<FileModel> _files     = [];
  bool            _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final files = await HistoryService.getHistory();
    setState(() { _files = files; _isLoading = false; });
  }

  // ─── Voice Command Handler ──────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('continue') || cmd.contains('resume') ||
        cmd.contains('last')) {
      if (_files.isNotEmpty) _openFile(_files.first);
    } else if (cmd.contains('back') || cmd.contains('home')) {
      Navigator.pop(context);
    } else {
      // Search by file name
      final match = _files.where((f) =>
          f.fileName.toLowerCase().contains(cmd)).toList();
      if (match.isNotEmpty) _openFile(match.first);
    }
  }

  void _openFile(FileModel file) {
    HistoryService.markOpened(file.id);
    Navigator.pushNamed(context, '/reader', arguments: file);
  }

  Future<void> _deleteFile(FileModel file) async {
    await HistoryService.deleteFromHistory(file.id);
    await _loadHistory();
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
        title: const Text('Study History',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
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
                    'Say "continue" or file name to open',
                    style: TextStyle(
                        color: purple.withOpacity(0.8), fontSize: 11),
                  ),
                ),
              ]),
            ),
          ),

          // Continue Reading (top card)
          if (_files.isNotEmpty) _buildContinueCard(_files.first),

          // All files
          Expanded(
            child: _files.isEmpty
                ? _buildEmpty()
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _files.length,
              itemBuilder: (_, i) => _buildFileCard(_files[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContinueCard(FileModel file) {
    return GestureDetector(
      onTap: () => _openFile(file),
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFF534AB7)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          Container(
            width: 50, height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.menu_book_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Continue Reading',
                    style: TextStyle(color: Colors.white70, fontSize: 11)),
                const SizedBox(height: 4),
                Text(file.fileName,
                    style: const TextStyle(color: Colors.white,
                        fontSize: 13, fontWeight: FontWeight.bold),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: file.progress,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white),
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(file.progressPercent,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.play_arrow_rounded,
                color: Colors.white, size: 20),
          ),
        ]),
      ),
    );
  }

  Widget _buildFileCard(FileModel file) {
    final isImage = file.fileType == 'image';
    final color   = isImage ? teal : coral;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: divider),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.13),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isImage ? Icons.image_outlined : Icons.picture_as_pdf_rounded,
            color: color, size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(file.fileName,
                  style: const TextStyle(color: Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w500),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(children: [
                Text(file.progressPercent,
                    style: const TextStyle(color: purple, fontSize: 11)),
                const Text(' · ', style: TextStyle(color: textSub)),
                Text('Page ${file.lastPage}/${file.totalPages}',
                    style: const TextStyle(color: textSub, fontSize: 11)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: file.progress,
                  backgroundColor: divider,
                  valueColor: const AlwaysStoppedAnimation<Color>(purple),
                  minHeight: 3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(children: [
          GestureDetector(
            onTap: () => _openFile(file),
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: purple.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => _deleteFile(file),
            child: const Icon(Icons.delete_outline, color: coral, size: 18),
          ),
        ]),
      ]),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.history, color: textSub.withOpacity(0.3), size: 72),
        const SizedBox(height: 16),
        const Text('No study history yet',
            style: TextStyle(color: textSub, fontSize: 16)),
        const SizedBox(height: 8),
        Text('Upload a file to start reading',
            style: TextStyle(color: textSub.withOpacity(0.6), fontSize: 13)),
      ]),
    );
  }
}