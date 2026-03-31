class AssignmentModel {
  final String   id;
  final String   teacherUid;
  final String   teacherName;
  final String   title;
  final String   description;
  final String?  fileUrl;       // attachment (optional)
  final String?  fileName;
  final DateTime dueDate;
  final DateTime createdAt;
  final List<String> submittedBy; // student UIDs

  AssignmentModel({
    required this.id,
    required this.teacherUid,
    required this.teacherName,
    required this.title,
    required this.description,
    this.fileUrl,
    this.fileName,
    required this.dueDate,
    required this.createdAt,
    this.submittedBy = const [],
  });

  factory AssignmentModel.fromMap(String id, Map<String, dynamic> map) {
    return AssignmentModel(
      id:           id,
      teacherUid:   map['teacherUid']   ?? '',
      teacherName:  map['teacherName']  ?? '',
      title:        map['title']        ?? '',
      description:  map['description']  ?? '',
      fileUrl:      map['fileUrl'],
      fileName:     map['fileName'],
      dueDate:      map['dueDate']?.toDate()   ?? DateTime.now(),
      createdAt:    map['createdAt']?.toDate() ?? DateTime.now(),
      submittedBy:  List<String>.from(map['submittedBy'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'teacherUid':  teacherUid,
      'teacherName': teacherName,
      'title':       title,
      'description': description,
      'fileUrl':     fileUrl,
      'fileName':    fileName,
      'dueDate':     dueDate,
      'createdAt':   createdAt,
      'submittedBy': submittedBy,
    };
  }

  bool isSubmittedBy(String uid) => submittedBy.contains(uid);

  bool get isOverdue => DateTime.now().isAfter(dueDate);

  String get dueDateFormatted {
    final d = dueDate;
    return '${d.day}/${d.month}/${d.year}';
  }
}


// ─── Submission Model ────────────────────────────────────────────────────────
class SubmissionModel {
  final String   id;
  final String   assignmentId;
  final String   studentUid;
  final String   studentName;
  final String?  fileUrl;
  final String?  fileName;
  final String?  note;
  final String?  feedback;      // teacher feedback
  final DateTime submittedAt;

  SubmissionModel({
    required this.id,
    required this.assignmentId,
    required this.studentUid,
    required this.studentName,
    this.fileUrl,
    this.fileName,
    this.note,
    this.feedback,
    required this.submittedAt,
  });

  factory SubmissionModel.fromMap(String id, Map<String, dynamic> map) {
    return SubmissionModel(
      id:            id,
      assignmentId:  map['assignmentId'] ?? '',
      studentUid:    map['studentUid']   ?? '',
      studentName:   map['studentName']  ?? '',
      fileUrl:       map['fileUrl'],
      fileName:      map['fileName'],
      note:          map['note'],
      feedback:      map['feedback'],
      submittedAt:   map['submittedAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'assignmentId': assignmentId,
      'studentUid':   studentUid,
      'studentName':  studentName,
      'fileUrl':      fileUrl,
      'fileName':     fileName,
      'note':         note,
      'feedback':     feedback,
      'submittedAt':  submittedAt,
    };
  }
}