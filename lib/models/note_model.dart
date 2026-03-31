class NoteModel {
  final String   id;
  final String   uid;
  final String   title;
  final String   content;
  final String?  fileId;       // linked file (optional)
  final String?  linkedFileName;
  final int?     linkedPage;
  final DateTime createdAt;
  final DateTime updatedAt;

  NoteModel({
    required this.id,
    required this.uid,
    required this.title,
    required this.content,
    this.fileId,
    this.linkedFileName,
    this.linkedPage,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id:              map['id']              ?? '',
      uid:             map['uid']             ?? '',
      title:           map['title']           ?? '',
      content:         map['content']         ?? '',
      fileId:          map['fileId'],
      linkedFileName:  map['linkedFileName'],
      linkedPage:      map['linkedPage'],
      createdAt:       map['createdAt'] is DateTime
          ? map['createdAt']
          : DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt:       map['updatedAt'] is DateTime
          ? map['updatedAt']
          : DateTime.parse(map['updatedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id':             id,
      'uid':            uid,
      'title':          title,
      'content':        content,
      'fileId':         fileId,
      'linkedFileName': linkedFileName,
      'linkedPage':     linkedPage,
      'createdAt':      createdAt.toIso8601String(),
      'updatedAt':      updatedAt.toIso8601String(),
    };
  }

  NoteModel copyWith({String? title, String? content}) {
    return NoteModel(
      id:             id,
      uid:            uid,
      title:          title   ?? this.title,
      content:        content ?? this.content,
      fileId:         fileId,
      linkedFileName: linkedFileName,
      linkedPage:     linkedPage,
      createdAt:      createdAt,
      updatedAt:      DateTime.now(),
    );
  }
}