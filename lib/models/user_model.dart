class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;   // 'student' | 'teacher'
  final String status; // 'approved' | 'pending'
  final String? institutionName;
  final String? employeeId;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.institutionName,
    this.employeeId,
    this.createdAt,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid:             uid,
      name:            map['name']            ?? '',
      email:           map['email']           ?? '',
      role:            map['role']            ?? 'student',
      status:          map['status']          ?? 'approved',
      institutionName: map['institutionName'],
      employeeId:      map['employeeId'],
      createdAt:       map['createdAt']?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name':            name,
      'email':           email,
      'role':            role,
      'status':          status,
      if (institutionName != null) 'institutionName': institutionName,
      if (employeeId      != null) 'employeeId':      employeeId,
    };
  }

  bool get isStudent => role == 'student';
  bool get isTeacher => role == 'teacher';
  bool get isApproved => status == 'approved';
}