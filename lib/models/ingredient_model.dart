import 'package:cloud_firestore/cloud_firestore.dart';

class IngredientModel {
  final String id;
  final String name;
  final String image; // Cloudinary URL
  final String unit; // Đơn vị đóng gói (VD: bịch, chai, hộp, gói...) - Tùy chọn
  final String weight; // Trọng lượng / Quy cách (VD: 500g, 1kg, 1L...) - Tùy chọn

  IngredientModel({
    required this.id,
    required this.name,
    this.image = '',
    this.unit = '',
    this.weight = '',
  });

  factory IngredientModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return IngredientModel(
      id: snapshot.id,
      name: data['name'] ?? '',
      image: data['image'] ?? '',
      unit: data['unit'] ?? '',
      weight: data['weight'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'image': image,
      'unit': unit,
      'weight': weight,
    };
  }

  // Tự động định dạng chuỗi hiển thị: "Rong biển (bịch : 500g)" hoặc "Rong biển"
  String get displaySpecification {
    final hasUnit = unit.trim().isNotEmpty;
    final hasWeight = weight.trim().isNotEmpty;

    if (hasUnit && hasWeight) {
      return '$name ($unit : $weight)';
    } else if (hasUnit) {
      return '$name ($unit)';
    } else if (hasWeight) {
      return '$name ($weight)';
    }
    return name;
  }
}
