// lib/models/user_model.dart

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String studentId;
  final bool isAdmin;
  final bool isBanned;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.studentId,
    this.isAdmin = false,
    this.isBanned = false,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      studentId: map['studentId'] ?? '',
      isAdmin: map['isAdmin'] ?? false,
      isBanned: map['isBanned'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'studentId': studentId,
      'isAdmin': isAdmin,
      'isBanned': isBanned,
    };
  }
}