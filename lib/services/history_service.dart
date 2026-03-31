import 'package:firebase_auth/firebase_auth.dart';
import '../models/file_model.dart';
import 'database_service.dart';

/// History Service — Study history save/load karta hai
/// History Screen aur Home Screen (Continue Reading) is service ko use karenge

class HistoryService {
  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ─── Get All History (recent files) ─────────────────────────────────────────
  static Future<List<FileModel>> getHistory() async {
    final uid = _uid;
    if (uid == null) return [];
    return DatabaseService.getFiles(uid);
  }

  // ─── Get Last Opened File (Continue Reading) ─────────────────────────────────
  static Future<FileModel?> getLastOpened() async {
    final history = await getHistory();
    if (history.isEmpty) return null;
    // SQLite already sorted by lastOpenedAt DESC
    return history.first;
  }

  // ─── Update Progress when reading ───────────────────────────────────────────
  static Future<void> updateProgress({
    required String fileId,
    required int    currentPage,
    required int    totalPages,
  }) async {
    final progress =
    totalPages > 0 ? currentPage / totalPages : 0.0;
    await DatabaseService.updateProgress(fileId, currentPage, progress);
  }

  // ─── Mark as opened (updates lastOpenedAt) ───────────────────────────────────
  static Future<void> markOpened(String fileId) async {
    final file = await DatabaseService.getFile(fileId);
    if (file == null) return;
    await DatabaseService.updateProgress(
        fileId, file.lastPage, file.progress);
  }

  // ─── Delete from history ─────────────────────────────────────────────────────
  static Future<void> deleteFromHistory(String fileId) async {
    await DatabaseService.deleteFile(fileId);
  }

  // ─── Stats for Home Screen ───────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getStats() async {
    final files = await getHistory();
    final completed =
        files.where((f) => f.progress >= 1.0).length;
    final avgProgress = files.isEmpty
        ? 0.0
        : files.map((f) => f.progress).reduce((a, b) => a + b) /
        files.length;

    return {
      'totalFiles': files.length,
      'completed':  completed,
      'avgProgress': (avgProgress * 100).toStringAsFixed(0),
    };
  }
}