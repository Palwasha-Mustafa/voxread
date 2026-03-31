class FileModel {
  final String id;
  final String uid;         // owner student
  final String fileName;
  final String fileType;    // 'pdf' | 'image' | 'text'
  final String? fileUrl;    // Firebase Storage URL (online)
  final String? localPath;  // SQLite local path (offline)
  final String? extractedText; // OCR extracted text
  final int    totalPages;
  final int    lastPage;
  final double progress;    // 0.0 to 1.0
  final DateTime uploadedAt;
  final DateTime? lastOpenedAt;

  FileModel({
    required this.id,
    required this.uid,
    required this.fileName,
    required this.fileType,
    this.fileUrl,
    this.localPath,
    this.extractedText,
    this.totalPages    = 1,
    this.lastPage      = 1,
    this.progress      = 0.0,
    required this.uploadedAt,
    this.lastOpenedAt,
  });

  factory FileModel.fromMap(Map<String, dynamic> map) {
    return FileModel(
      id:            map['id']            ?? '',
      uid:           map['uid']           ?? '',
      fileName:      map['fileName']      ?? '',
      fileType:      map['fileType']      ?? 'pdf',
      fileUrl:       map['fileUrl'],
      localPath:     map['localPath'],
      extractedText: map['extractedText'],
      totalPages:    map['totalPages']    ?? 1,
      lastPage:      map['lastPage']      ?? 1,
      progress:      (map['progress']     ?? 0.0).toDouble(),
      uploadedAt:    map['uploadedAt'] is DateTime
          ? map['uploadedAt']
          : DateTime.parse(map['uploadedAt'] ?? DateTime.now().toIso8601String()),
      lastOpenedAt: map['lastOpenedAt'] != null
          ? (map['lastOpenedAt'] is DateTime
          ? map['lastOpenedAt']
          : DateTime.parse(map['lastOpenedAt']))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id':            id,
      'uid':           uid,
      'fileName':      fileName,
      'fileType':      fileType,
      'fileUrl':       fileUrl,
      'localPath':     localPath,
      'extractedText': extractedText,
      'totalPages':    totalPages,
      'lastPage':      lastPage,
      'progress':      progress,
      'uploadedAt':    uploadedAt.toIso8601String(),
      'lastOpenedAt':  lastOpenedAt?.toIso8601String(),
    };
  }

  FileModel copyWith({
    int?      lastPage,
    double?   progress,
    DateTime? lastOpenedAt,
    String?   extractedText,
    String?   localPath,
    String?   fileUrl,
  }) {
    return FileModel(
      id:            id,
      uid:           uid,
      fileName:      fileName,
      fileType:      fileType,
      fileUrl:       fileUrl       ?? this.fileUrl,
      localPath:     localPath     ?? this.localPath,
      extractedText: extractedText ?? this.extractedText,
      totalPages:    totalPages,
      lastPage:      lastPage      ?? this.lastPage,
      progress:      progress      ?? this.progress,
      uploadedAt:    uploadedAt,
      lastOpenedAt:  lastOpenedAt  ?? this.lastOpenedAt,
    );
  }

  bool get isAvailableOffline => localPath != null;
  String get progressPercent  => '${(progress * 100).toStringAsFixed(0)}%';
}