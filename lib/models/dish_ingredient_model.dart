import 'package:cloud_firestore/cloud_firestore.dart';

class DishIngredientModel {
  final String id;
  final String ingredientId;
  final String ingredientName;
  final String ingredientImage;
  final double quantity;
  final String unit;

  DishIngredientModel({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    this.ingredientImage = '',
    required this.quantity,
    required this.unit,
  });

  factory DishIngredientModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return DishIngredientModel(
      id: snapshot.id,
      ingredientId: data['ingredient_id'] ?? '',
      ingredientName: data['ingredient_name'] ?? '',
      ingredientImage: data['ingredient_image'] ?? '',
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: data['unit'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ingredient_id': ingredientId,
      'ingredient_name': ingredientName,
      'ingredient_image': ingredientImage,
      'quantity': quantity,
      'unit': unit,
    };
  }
}
