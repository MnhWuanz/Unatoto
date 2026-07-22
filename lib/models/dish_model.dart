import 'package:cloud_firestore/cloud_firestore.dart';

class DishModel {
  final String id;
  final String name;
  final String description;
  final String thumbnail; // Cloudinary URL
  final bool isActive;
  final int prepTimeMinutes; // Thời gian làm món (phút)
  final List<String> areaIds; // Danh sách ID khu vực chế biến (Sashimi, Nướng...)
  final String createdBy;
  final String updatedBy; // Người cập nhật gần nhất
  final DateTime? createdAt;
  final DateTime? updatedAt;

  DishModel({
    required this.id,
    required this.name,
    this.description = '',
    this.thumbnail = '',
    this.isActive = true,
    this.prepTimeMinutes = 15,
    this.areaIds = const [],
    required this.createdBy,
    this.updatedBy = '',
    this.createdAt,
    this.updatedAt,
  });

  factory DishModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return DishModel(
      id: snapshot.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      thumbnail: data['thumbnail'] ?? '',
      isActive: data['is_active'] ?? true,
      prepTimeMinutes: (data['prep_time_minutes'] as num?)?.toInt() ?? 15,
      areaIds: List<String>.from(data['area_ids'] ?? []),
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
      'prep_time_minutes': prepTimeMinutes,
      'area_ids': areaIds,
      'created_by': createdBy,
      'updated_by': updatedBy,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
