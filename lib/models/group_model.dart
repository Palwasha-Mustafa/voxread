class GroupModel {
  final String       id;
  final String       name;
  final String       createdBy;   // uid
  final String       createdByName;
  final List<String> members;     // uids
  final List<String> sharedFileIds;
  final DateTime     createdAt;
  final bool         isActive;

  GroupModel({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.createdByName,
    this.members       = const [],
    this.sharedFileIds = const [],
    required this.createdAt,
    this.isActive = true,
  });

  factory GroupModel.fromMap(String id, Map<String, dynamic> map) {
    return GroupModel(
      id:            id,
      name:          map['name']          ?? '',
      createdBy:     map['createdBy']     ?? '',
      createdByName: map['createdByName'] ?? '',
      members:       List<String>.from(map['members']       ?? []),
      sharedFileIds: List<String>.from(map['sharedFileIds'] ?? []),
      createdAt:     map['createdAt']?.toDate() ?? DateTime.now(),
      isActive:      map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name':          name,
      'createdBy':     createdBy,
      'createdByName': createdByName,
      'members':       members,
      'sharedFileIds': sharedFileIds,
      'createdAt':     createdAt,
      'isActive':      isActive,
    };
  }

  bool isMember(String uid)  => members.contains(uid);
  int  get memberCount       => members.length;
}


// ─── Group Message Model ─────────────────────────────────────────────────────
class GroupMessageModel {
  final String   id;
  final String   groupId;
  final String   senderUid;
  final String   senderName;
  final String   message;
  final DateTime sentAt;

  GroupMessageModel({
    required this.id,
    required this.groupId,
    required this.senderUid,
    required this.senderName,
    required this.message,
    required this.sentAt,
  });

  factory GroupMessageModel.fromMap(String id, Map<String, dynamic> map) {
    return GroupMessageModel(
      id:         id,
      groupId:    map['groupId']    ?? '',
      senderUid:  map['senderUid']  ?? '',
      senderName: map['senderName'] ?? '',
      message:    map['message']    ?? '',
      sentAt:     map['sentAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'groupId':    groupId,
      'senderUid':  senderUid,
      'senderName': senderName,
      'message':    message,
      'sentAt':     sentAt,
    };
  }
}