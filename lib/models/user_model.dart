import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { admin, employee }

extension UserRoleExtension on UserRole {
  String toName() {
    return this == UserRole.admin ? 'ADMIN' : 'EMPLOYEE';
  }

  static UserRole fromName(String name) {
    return name.toUpperCase() == 'ADMIN' ? UserRole.admin : UserRole.employee;
  }
}

class UserModel {
  final String id;
  final String username;
  final String fullName;
  final UserRole role;
  final bool isActive;
  final String avatar;
  final List<String> accessAreas;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.isActive = true,
    this.avatar = '',
    this.accessAreas = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return UserModel(
      id: snapshot.id,
      username: data['username'] ?? '',
      fullName: data['full_name'] ?? '',
      role: UserRoleExtension.fromName(data['role'] ?? 'EMPLOYEE'),
      isActive: data['is_active'] ?? true,
      avatar: data['avatar'] ?? '',
      accessAreas: List<String>.from(data['access_areas'] ?? []),
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'username': username,
      'full_name': fullName,
      'role': role.toName(),
      'is_active': isActive,
      'avatar': avatar,
      'access_areas': accessAreas,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
