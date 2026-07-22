import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ingredient_model.dart';

class IngredientService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Lấy danh sách tất cả nguyên liệu (realtime)
  Stream<List<IngredientModel>> getIngredients() {
    return _firestore
        .collection('ingredients')
        .orderBy('name')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => IngredientModel.fromFirestore(doc)).toList());
  }

  // Thêm nguyên liệu mới (kèm đơn vị & trọng lượng tùy chọn)
  Future<String> addIngredient({
    required String name,
    String image = '',
    String unit = '',
    String weight = '',
  }) async {
    final doc = await _firestore.collection('ingredients').add({
      'name': name,
      'image': image,
      'unit': unit,
      'weight': weight,
    });
    return doc.id;
  }

  // Cập nhật nguyên liệu
  Future<void> updateIngredient({
    required String ingredientId,
    required String name,
    String image = '',
    String unit = '',
    String weight = '',
  }) async {
    await _firestore.collection('ingredients').doc(ingredientId).update({
      'name': name,
      'image': image,
      'unit': unit,
      'weight': weight,
    });
  }

  // Xóa nguyên liệu
  Future<void> deleteIngredient(String ingredientId) async {
    await _firestore.collection('ingredients').doc(ingredientId).delete();
  }
}
