import 'package:flutter_tts/flutter_tts.dart';

/// TTS Service — Text ko awaaz mein convert karta hai
/// Reader Screen is service ko use karegi

class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static bool _isPlaying = false;
  static bool _isPaused  = false;

  static bool get isPlaying => _isPlaying;
  static bool get isPaused  => _isPaused;

  // ─── Initialize ─────────────────────────────────────────────────────────────
  static Future<void> init() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);   // normal reading speed
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setStartHandler(() => _isPlaying = true);
    _tts.setCompletionHandler(() {
      _isPlaying = false;
      _isPaused  = false;
    });
    _tts.setCancelHandler(() {
      _isPlaying = false;
      _isPaused  = false;
    });
    _tts.setErrorHandler((_) {
      _isPlaying = false;
      _isPaused  = false;
    });
  }

  // ─── Speak ──────────────────────────────────────────────────────────────────
  static Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    await _tts.stop();
    _isPaused  = false;
    _isPlaying = true;
    await _tts.speak(text);
  }

  // ─── Pause ──────────────────────────────────────────────────────────────────
  static Future<void> pause() async {
    if (_isPlaying) {
      await _tts.pause();
      _isPlaying = false;
      _isPaused  = true;
    }
  }

  // ─── Resume ─────────────────────────────────────────────────────────────────
  static Future<void> resume() async {
    if (_isPaused) {
      // flutter_tts resume nahi karta — phir se speak karna parta hai
      // Reader screen current text pass karegi
      _isPaused = false;
    }
  }

  // ─── Stop ───────────────────────────────────────────────────────────────────
  static Future<void> stop() async {
    await _tts.stop();
    _isPlaying = false;
    _isPaused  = false;
  }

  // ─── Speed Control ──────────────────────────────────────────────────────────
  static Future<void> setSpeed(double rate) async {
    // rate: 0.1 (slow) to 1.0 (fast)
    await _tts.setSpeechRate(rate.clamp(0.1, 1.0));
  }

  // ─── Pitch Control ──────────────────────────────────────────────────────────
  static Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch.clamp(0.5, 2.0));
  }

  // ─── Available Languages ────────────────────────────────────────────────────
  static Future<List<String>> getLanguages() async {
    final langs = await _tts.getLanguages;
    return List<String>.from(langs ?? []);
  }

  static Future<void> setLanguage(String lang) async {
    await _tts.setLanguage(lang);
  }

  // ─── Dispose ────────────────────────────────────────────────────────────────
  static Future<void> dispose() async {
    await _tts.stop();
  }
}