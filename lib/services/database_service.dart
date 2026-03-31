import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/file_model.dart';
import '../models/note_model.dart';

/// Database Service — SQLite offline storage
/// Files aur Notes offline save/load karta hai

class DatabaseService {
  static Database? _db;

  // ─── Initialize ─────────────────────────────────────────────────────────────
  static Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'voxread.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Files table
        await db.execute('''
          CREATE TABLE files (
            id            TEXT PRIMARY KEY,
            uid           TEXT NOT NULL,
            fileName      TEXT NOT NULL,
            fileType      TEXT NOT NULL,
            fileUrl       TEXT,
            localPath     TEXT,
            extractedText TEXT,
            totalPages    INTEGER DEFAULT 1,
            lastPage      INTEGER DEFAULT 1,
            progress      REAL    DEFAULT 0.0,
            uploadedAt    TEXT    NOT NULL,
            lastOpenedAt  TEXT
          )
        ''');

        // Notes table
        await db.execute('''
          CREATE TABLE notes (
            id             TEXT PRIMARY KEY,
            uid            TEXT NOT NULL,
            title          TEXT NOT NULL,
            content        TEXT NOT NULL,
            fileId         TEXT,
            linkedFileName TEXT,
            linkedPage     INTEGER,
            createdAt      TEXT NOT NULL,
            updatedAt      TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // FILE OPERATIONS
  // ════════════════════════════════════════════════════════════════════════════

  // ─── Save File ───────────────────────────────────────────────────────────────
  static Future<void> saveFile(FileModel file) async {
    final database = await db;
    await database.insert(
      'files',
      file.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ─── Get All Files for User ──────────────────────────────────────────────────
  static Future<List<FileModel>> getFiles(String uid) async {
    final database = await db;
    final maps = await database.query(
      'files',
      where:   'uid = ?',
      whereArgs: [uid],
      orderBy: 'lastOpenedAt DESC',
    );
    return maps.map((m) => FileModel.fromMap(m)).toList();
  }

  // ─── Get Single File ─────────────────────────────────────────────────────────
  static Future<FileModel?> getFile(String id) async {
    final database = await db;
    final maps = await database.query(
      'files',
      where:     'id = ?',
      whereArgs: [id],
      limit:     1,
    );
    if (maps.isEmpty) return null;
    return FileModel.fromMap(maps.first);
  }

  // ─── Update Progress ─────────────────────────────────────────────────────────
  static Future<void> updateProgress(String id, int lastPage, double progress) async {
    final database = await db;
    await database.update(
      'files',
      {
        'lastPage':     lastPage,
        'progress':     progress,
        'lastOpenedAt': DateTime.now().toIso8601String(),
      },
      where:     'id = ?',
      whereArgs: [id],
    );
  }

  // ─── Delete File ─────────────────────────────────────────────────────────────
  static Future<void> deleteFile(String id) async {
    final database = await db;
    await database.delete('files', where: 'id = ?', whereArgs: [id]);
  }

  // ════════════════════════════════════════════════════════════════════════════
  // NOTE OPERATIONS
  // ════════════════════════════════════════════════════════════════════════════

  // ─── Save Note ───────────────────────────────────────────────────────────────
  static Future<void> saveNote(NoteModel note) async {
    final database = await db;
    await database.insert(
      'notes',
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ─── Get All Notes for User ──────────────────────────────────────────────────
  static Future<List<NoteModel>> getNotes(String uid) async {
    final database = await db;
    final maps = await database.query(
      'notes',
      where:     'uid = ?',
      whereArgs: [uid],
      orderBy:   'updatedAt DESC',
    );
    return maps.map((m) => NoteModel.fromMap(m)).toList();
  }

  // ─── Get Notes for a File ────────────────────────────────────────────────────
  static Future<List<NoteModel>> getNotesForFile(String fileId) async {
    final database = await db;
    final maps = await database.query(
      'notes',
      where:     'fileId = ?',
      whereArgs: [fileId],
      orderBy:   'updatedAt DESC',
    );
    return maps.map((m) => NoteModel.fromMap(m)).toList();
  }

  // ─── Update Note ─────────────────────────────────────────────────────────────
  static Future<void> updateNote(NoteModel note) async {
    final database = await db;
    await database.update(
      'notes',
      note.toMap(),
      where:     'id = ?',
      whereArgs: [note.id],
    );
  }

  // ─── Delete Note ─────────────────────────────────────────────────────────────
  static Future<void> deleteNote(String id) async {
    final database = await db;
    await database.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Close DB ───────────────────────────────────────────────────────────────
  static Future<void> close() async {
    final database = await db;
    await database.close();
    _db = null;
  }
}