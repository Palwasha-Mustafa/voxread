import 'package:speech_to_text/speech_to_text.dart' as stt;

/// STT Service — Voice ko text mein convert karta hai
/// VoiceFAB aur Reader Screen dono is service ko use karenge

class SttService {
  static final stt.SpeechToText _speech = stt.SpeechToText();
  static bool _isListening = false;
  static bool _isAvailable = false;

  static bool get isListening  => _isListening;
  static bool get isAvailable  => _isAvailable;

  // ─── Initialize ─────────────────────────────────────────────────────────────
  static Future<bool> init() async {
    _isAvailable = await _speech.initialize(
      onError:  (e) => _isListening = false,
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') _isListening = false;
      },
    );
    return _isAvailable;
  }

  // ─── Start Listening ─────────────────────────────────────────────────────────
  /// [onResult]  — final recognized text milti hai
  /// [onPartial] — typing effect ke liye partial results (optional)
  static Future<void> startListening({
    required Function(String text) onResult,
    Function(String partial)? onPartial,
    Duration listenFor  = const Duration(seconds: 30),
    Duration pauseFor   = const Duration(seconds: 4),
  }) async {
    if (!_isAvailable) await init();
    if (_isListening) return;

    _isListening = true;

    _speech.listen(
      onResult: (result) {
        if (result.finalResult) {
          _isListening = false;
          onResult(result.recognizedWords);
        } else if (onPartial != null) {
          onPartial(result.recognizedWords);
        }
      },
      listenFor:      listenFor,
      pauseFor:       pauseFor,
      partialResults: onPartial != null,
    );
  }

  // ─── Stop Listening ──────────────────────────────────────────────────────────
  static Future<void> stopListening() async {
    await _speech.stop();
    _isListening = false;
  }

  // ─── Cancel ──────────────────────────────────────────────────────────────────
  static Future<void> cancel() async {
    await _speech.cancel();
    _isListening = false;
  }

  // ─── Voice Command Parser ────────────────────────────────────────────────────
  /// Reader screen ke voice commands parse karta hai
  static ReaderCommand parseReaderCommand(String words) {
    final w = words.toLowerCase().trim();

    if (w.contains('pause') || w.contains('stop'))   return ReaderCommand.pause;
    if (w.contains('resume') || w.contains('play') ||
        w.contains('continue'))                       return ReaderCommand.resume;
    if (w.contains('next') || w.contains('forward')) return ReaderCommand.nextPage;
    if (w.contains('back') || w.contains('previous') ||
        w.contains('prev'))                           return ReaderCommand.prevPage;
    if (w.contains('faster') || w.contains('speed up')) return ReaderCommand.faster;
    if (w.contains('slower') || w.contains('slow down')) return ReaderCommand.slower;
    if (w.contains('repeat') || w.contains('again'))  return ReaderCommand.repeat;
    if (w.contains('note') || w.contains('save'))     return ReaderCommand.saveNote;

    // "go to page 5"
    final pageMatch = RegExp(r'page\s*(\d+)').firstMatch(w);
    if (pageMatch != null) return ReaderCommand.jumpToPage;

    return ReaderCommand.unknown;
  }

  /// "go to page 5" se page number nikalti hai
  static int? extractPageNumber(String words) {
    final match = RegExp(r'page\s*(\d+)').firstMatch(words.toLowerCase());
    if (match != null) return int.tryParse(match.group(1) ?? '');
    return null;
  }
}

// ─── Reader Voice Commands ───────────────────────────────────────────────────
enum ReaderCommand {
  pause,
  resume,
  nextPage,
  prevPage,
  faster,
  slower,
  repeat,
  saveNote,
  jumpToPage,
  unknown,
}