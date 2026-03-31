import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// OCR Service — Image/PDF se text extract karta hai
/// Upload Screen is service ko use karegi

class OcrService {
  static final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  // ─── Image se Text Extract ───────────────────────────────────────────────────
  static Future<String> extractFromImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognized = await _recognizer.processImage(inputImage);
      return recognized.text.trim();
    } catch (e) {
      return '';
    }
  }

  // ─── PDF se Text Extract ─────────────────────────────────────────────────────
  /// PDF ke liye: har page ko image mein convert karke OCR lagate hain
  /// [pageImages] — PDF ke pages ki image files (render karke pass karo)
  static Future<Map<int, String>> extractFromPdfPages(
      List<File> pageImages) async {
    final Map<int, String> pageTexts = {};

    for (int i = 0; i < pageImages.length; i++) {
      final text = await extractFromImage(pageImages[i]);
      pageTexts[i + 1] = text; // page numbers 1-indexed
    }

    return pageTexts;
  }

  // ─── Full Text Join ──────────────────────────────────────────────────────────
  static String joinPageTexts(Map<int, String> pageTexts) {
    final buffer = StringBuffer();
    final sortedKeys = pageTexts.keys.toList()..sort();
    for (final key in sortedKeys) {
      buffer.write('--- Page $key ---\n');
      buffer.write(pageTexts[key]);
      buffer.write('\n\n');
    }
    return buffer.toString().trim();
  }

  // ─── Page Text Nikalna ───────────────────────────────────────────────────────
  static String getPageText(String fullText, int page) {
    final marker = '--- Page $page ---';
    final nextMarker = '--- Page ${page + 1} ---';

    final start = fullText.indexOf(marker);
    if (start == -1) return fullText; // single page

    final contentStart = start + marker.length;
    final end = fullText.indexOf(nextMarker, contentStart);

    if (end == -1) {
      return fullText.substring(contentStart).trim();
    }
    return fullText.substring(contentStart, end).trim();
  }

  // ─── Dispose ────────────────────────────────────────────────────────────────
  static void dispose() {
    _recognizer.close();
  }
}