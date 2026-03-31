import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/file_model.dart';
import '../../services/tts_service.dart';
import '../../services/stt_service.dart';
import '../../services/history_service.dart';
import '../../services/ocr_service.dart';
import '../../widgets/voice_fab.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  FileModel? _file;
  bool   _isPlaying  = false;
  bool   _isLoading  = true;
  int    _currentPage = 1;
  double _speed       = 0.5;
  String _currentPageText = '';
  bool   _ttsInited  = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await TtsService.init();
    _ttsInited = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is FileModel && _file == null) {
      _file = args;
      _currentPage = _file!.lastPage;
      _loadPage(_currentPage);
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _loadPage(int page) {
    setState(() => _isLoading = true);
    if (_file?.extractedText != null && _file!.extractedText!.isNotEmpty) {
      _currentPageText = OcrService.getPageText(
          _file!.extractedText!, page);
    } else {
      _currentPageText = 'No text available for this page.';
    }
    setState(() { _currentPage = page; _isLoading = false; });
  }

  // ─── TTS Controls ──────────────────────────────────────────────────────────
  Future<void> _play() async {
    if (_currentPageText.isEmpty) return;
    await TtsService.speak(_currentPageText);
    setState(() => _isPlaying = true);
    _saveProgress();
  }

  Future<void> _pause() async {
    await TtsService.pause();
    setState(() => _isPlaying = false);
  }

  Future<void> _stop() async {
    await TtsService.stop();
    setState(() => _isPlaying = false);
  }

  void _nextPage() {
    if (_file == null) return;
    if (_currentPage < _file!.totalPages) {
      _stop();
      _loadPage(_currentPage + 1);
    }
  }

  void _prevPage() {
    if (_currentPage > 1) {
      _stop();
      _loadPage(_currentPage - 1);
    }
  }

  void _jumpToPage(int page) {
    if (_file == null) return;
    final p = page.clamp(1, _file!.totalPages);
    _stop();
    _loadPage(p);
  }

  void _setSpeed(double s) async {
    setState(() => _speed = s);
    await TtsService.setSpeed(s);
  }

  void _saveProgress() {
    if (_file == null) return;
    HistoryService.updateProgress(
      fileId:      _file!.id,
      currentPage: _currentPage,
      totalPages:  _file!.totalPages,
    );
  }

  // ─── Voice Commands ─────────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = SttService.parseReaderCommand(words);
    switch (cmd) {
      case ReaderCommand.pause:    _pause(); break;
      case ReaderCommand.resume:   _isPlaying ? _pause() : _play(); break;
      case ReaderCommand.nextPage: _nextPage(); break;
      case ReaderCommand.prevPage: _prevPage(); break;
      case ReaderCommand.faster:   _setSpeed((_speed + 0.1).clamp(0.1, 1.0)); break;
      case ReaderCommand.slower:   _setSpeed((_speed - 0.1).clamp(0.1, 1.0)); break;
      case ReaderCommand.repeat:   _play(); break;
      case ReaderCommand.saveNote:
        Navigator.pushNamed(context, '/notebook',
            arguments: {'fileId': _file?.id, 'page': _currentPage});
        break;
      case ReaderCommand.jumpToPage:
        final p = SttService.extractPageNumber(words);
        if (p != null) _jumpToPage(p);
        break;
      case ReaderCommand.unknown:
        _showSnack('Try: "pause", "next page", "previous", "faster", "save note"');
        break;
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: purple.withOpacity(0.85),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  void dispose() {
    TtsService.stop();
    super.dispose();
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
          onPressed: () { _stop(); Navigator.pop(context); },
        ),
        title: Text(
          _file?.fileName ?? 'Reader',
          style: const TextStyle(color: Colors.white, fontSize: 14,
              fontWeight: FontWeight.bold),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.note_add_outlined, color: textSub),
            onPressed: () => Navigator.pushNamed(context, '/notebook',
                arguments: {'fileId': _file?.id, 'page': _currentPage}),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: purple))
          : Column(
        children: [
          // ── Progress bar ─────────────────────────────────────────────
          if (_file != null)
            LinearProgressIndicator(
              value: _file!.totalPages > 0
                  ? _currentPage / _file!.totalPages
                  : 0,
              backgroundColor: divider,
              valueColor: const AlwaysStoppedAnimation<Color>(purple),
              minHeight: 3,
            ),

          // ── Voice hint ───────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                  'Say: "pause", "next page", "previous", "faster", "save note"',
                  style: TextStyle(
                      color: purple.withOpacity(0.8), fontSize: 11),
                ),
              ),
            ]),
          ),

          // ── Page text ────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Page header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _file?.fileName ?? '',
                        style: const TextStyle(
                            color: textSub, fontSize: 12),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: purple.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Page $_currentPage / ${_file?.totalPages ?? 1}',
                          style: const TextStyle(
                              color: purple, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Text content
                  _currentPageText.isEmpty
                      ? Center(
                    child: Column(children: [
                      const SizedBox(height: 40),
                      Icon(Icons.text_snippet_outlined,
                          color: textSub.withOpacity(0.4), size: 60),
                      const SizedBox(height: 16),
                      const Text('No text found on this page',
                          style: TextStyle(color: textSub)),
                    ]),
                  )
                      : Text(
                    _currentPageText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.8,
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),

          // ── Controls ─────────────────────────────────────────────────
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Speed slider
          Row(children: [
            const Icon(Icons.slow_motion_video, color: textSub, size: 18),
            Expanded(
              child: Slider(
                value: _speed,
                min: 0.1, max: 1.0, divisions: 9,
                activeColor: purple,
                inactiveColor: divider,
                onChanged: _setSpeed,
              ),
            ),
            const Icon(Icons.fast_forward, color: textSub, size: 18),
          ]),

          const SizedBox(height: 12),

          // Main controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Prev page
              _controlBtn(
                icon: Icons.skip_previous_rounded,
                color: textSub,
                size: 32,
                onTap: _prevPage,
              ),
              // Back 10s (re-read)
              _controlBtn(
                icon: Icons.replay_10_rounded,
                color: textSub,
                size: 32,
                onTap: _play,
              ),
              // Play/Pause (main)
              GestureDetector(
                onTap: _isPlaying ? _pause : _play,
                child: Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: purple,
                    boxShadow: [
                      BoxShadow(
                        color: purple.withOpacity(0.4),
                        blurRadius: 16, spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white, size: 32,
                  ),
                ),
              ),
              // Forward
              _controlBtn(
                icon: Icons.forward_10_rounded,
                color: textSub,
                size: 32,
                onTap: _nextPage,
              ),
              // Next page
              _controlBtn(
                icon: Icons.skip_next_rounded,
                color: textSub,
                size: 32,
                onTap: _nextPage,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Page navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: _prevPage,
                child: const Text('← Previous',
                    style: TextStyle(color: purple, fontSize: 13)),
              ),
              Text(
                'Page $_currentPage of ${_file?.totalPages ?? 1}',
                style: const TextStyle(color: textSub, fontSize: 12),
              ),
              GestureDetector(
                onTap: _nextPage,
                child: const Text('Next →',
                    style: TextStyle(color: purple, fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _controlBtn({
    required IconData icon,
    required Color color,
    required double size,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, color: color, size: size),
    );
  }
}