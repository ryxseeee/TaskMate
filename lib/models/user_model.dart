import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? department;
  final String? studentId;
  final String? photoUrl;
  final bool notificationEnabled;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.department,
    this.studentId,
    this.photoUrl,
    this.notificationEnabled = true,
    required this.createdAt,
  });

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? department,
    String? studentId,
    String? photoUrl,
    bool? notificationEnabled,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      department: department ?? this.department,
      studentId: studentId ?? this.studentId,
      photoUrl: photoUrl ?? this.photoUrl,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'department': department,
      'studentId': studentId,
      'photoUrl': photoUrl,
      'notificationEnabled': notificationEnabled,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, [String? uid]) {
    DateTime parseTimestamp(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return UserModel(
      uid: uid ?? (map['uid'] as String? ?? ''),
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Student',
      department: map['department'] as String?,
      studentId: map['studentId'] as String?,
      photoUrl: map['photoUrl'] as String?,
      notificationEnabled: map['notificationEnabled'] as bool? ?? true,
      createdAt: parseTimestamp(map['createdAt']),
    );
  }
}
