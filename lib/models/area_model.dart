import 'package:cloud_firestore/cloud_firestore.dart';

class AreaModel {
  final String id;
  final String name;
  final int sortOrder;
  final String image; // URL hình ảnh đại diện khu vực

  AreaModel({
    required this.id,
    required this.name,
    this.sortOrder = 0,
    this.image = '',
  });

  factory AreaModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return AreaModel(
      id: snapshot.id,
      name: data['name'] ?? '',
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 0,
      image: data['image'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'sort_order': sortOrder,
      'image': image,
    };
  }
}
