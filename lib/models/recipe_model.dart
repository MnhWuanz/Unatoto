import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeModel {
  final String id;
  final String name;
  final String description;
  final String thumbnail;
  final bool isActive;
  final String createdBy;
  final String updatedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  RecipeModel({
    required this.id,
    required this.name,
    this.description = '',
    this.thumbnail = '',
    this.isActive = true,
    required this.createdBy,
    this.updatedBy = '',
    this.createdAt,
    this.updatedAt,
  });

  factory RecipeModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return RecipeModel(
      id: snapshot.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      thumbnail: data['thumbnail'] ?? '',
      isActive: data['is_active'] ?? true,
      createdBy: data['created_by'] ?? '',
      updatedBy: data['updated_by'] ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'thumbnail': thumbnail,
      'is_active': isActive,
      'created_by': createdBy,
      'updated_by': updatedBy,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
