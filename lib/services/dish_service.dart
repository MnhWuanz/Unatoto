import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/dish_model.dart';
import '../models/recipe_step_model.dart';
import '../models/dish_ingredient_model.dart';
import '../models/dish_history_model.dart';

class DishService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── READ ──────────────────────────────────────────────────────────────

  // Lấy tất cả món ăn trong hệ thống
  Stream<List<DishModel>> getAllDishes() {
    return _firestore.collection('dishes').snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => DishModel.fromFirestore(doc)).toList();
      list.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  // Lấy danh sách món ăn theo Khu Vực (area_id)
  Stream<List<DishModel>> getDishesByArea(String areaId) {
    if (areaId == 'all') return getAllDishes();
    return _firestore.collection('dishes').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => DishModel.fromFirestore(doc))
          .where((dish) => dish.areaIds.contains(areaId))
          .toList();
      list.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  // Lấy 1 món ăn theo ID
  Future<DishModel?> getDishById(String dishId) async {
    final doc = await _firestore.collection('dishes').doc(dishId).get();
    if (!doc.exists) return null;
    return DishModel.fromFirestore(doc);
  }

  // Lấy danh sách các bước chế biến (RecipeSteps) của 1 món
  Stream<List<RecipeStepModel>> getRecipeSteps(String dishId) {
    return _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('recipe_steps')
        .orderBy('step_number', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => RecipeStepModel.fromFirestore(doc)).toList());
  }

  // Lấy danh sách nguyên liệu và định lượng của 1 món
  Stream<List<DishIngredientModel>> getDishIngredients(String dishId) {
    return _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('dish_ingredients')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => DishIngredientModel.fromFirestore(doc)).toList());
  }

  // Lấy lịch sử chỉnh sửa của 1 món
  Stream<List<DishHistoryModel>> getDishHistory(String dishId) {
    return _firestore
        .collection('dish_histories')
        .where('dish_id', isEqualTo: dishId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => DishHistoryModel.fromFirestore(doc)).toList());
  }

  // ── CREATE ─────────────────────────────────────────────────────────────

  // Thêm món ăn mới, trả về document ID
  Future<String> addDish(DishModel dish) async {
    final doc = await _firestore.collection('dishes').add(dish.toFirestore());
    return doc.id;
  }

  // Thêm bước chế biến cho 1 món
  Future<String> addRecipeStep({
    required String dishId,
    required int stepNumber,
    required String title,
    String description = '',
    String image = '',
    int timeMinutes = 0,
    String proTip = '',
  }) async {
    final doc = await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('recipe_steps')
        .add({
      'step_number': stepNumber,
      'title': title,
      'description': description,
      'image': image,
      'time_minutes': timeMinutes,
      'pro_tip': proTip,
    });
    return doc.id;
  }

  // Thêm nguyên liệu + định lượng cho 1 món
  Future<String> addDishIngredient({
    required String dishId,
    required String ingredientId,
    required String ingredientName,
    String ingredientImage = '',
    required double quantity,
    required String unit,
  }) async {
    final doc = await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('dish_ingredients')
        .add({
      'ingredient_id': ingredientId,
      'ingredient_name': ingredientName,
      'ingredient_image': ingredientImage,
      'quantity': quantity,
      'unit': unit,
    });
    return doc.id;
  }

  // ── UPDATE ─────────────────────────────────────────────────────────────

  // Cập nhật thông tin món ăn
  Future<void> updateDish({
    required String dishId,
    String? name,
    String? description,
    String? thumbnail,
    List<String>? areaIds,
    bool? isActive,
    int? prepTimeMinutes,
    String? updatedBy,
  }) async {
    final Map<String, dynamic> updates = {
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (name != null) updates['name'] = name;
    if (description != null) updates['description'] = description;
    if (thumbnail != null) updates['thumbnail'] = thumbnail;
    if (areaIds != null) updates['area_ids'] = areaIds;
    if (isActive != null) updates['is_active'] = isActive;
    if (prepTimeMinutes != null) updates['prep_time_minutes'] = prepTimeMinutes;
    if (updatedBy != null) updates['updated_by'] = updatedBy;

    await _firestore.collection('dishes').doc(dishId).update(updates);
  }

  // Cập nhật bước chế biến
  Future<void> updateRecipeStep({
    required String dishId,
    required String stepId,
    String? title,
    String? description,
    String? image,
    int? stepNumber,
  }) async {
    final Map<String, dynamic> updates = {};
    if (title != null) updates['title'] = title;
    if (description != null) updates['description'] = description;
    if (image != null) updates['image'] = image;
    if (stepNumber != null) updates['step_number'] = stepNumber;

    await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('recipe_steps')
        .doc(stepId)
        .update(updates);
  }

  // ── DELETE ─────────────────────────────────────────────────────────────

  // Xóa mềm món ăn (set is_active = false)
  Future<void> softDeleteDish(String dishId) async {
    await _firestore.collection('dishes').doc(dishId).update({
      'is_active': false,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Xóa cứng món ăn (xóa hẳn khỏi Firestore)
  Future<void> deleteDish(String dishId) async {
    // Xóa các sub-collections trước
    final steps = await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('recipe_steps')
        .get();
    for (final doc in steps.docs) {
      await doc.reference.delete();
    }

    final dishIngredients = await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('dish_ingredients')
        .get();
    for (final doc in dishIngredients.docs) {
      await doc.reference.delete();
    }

    // Xóa document món ăn
    await _firestore.collection('dishes').doc(dishId).delete();
  }

  // Xóa bước chế biến
  Future<void> deleteRecipeStep({
    required String dishId,
    required String stepId,
  }) async {
    await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('recipe_steps')
        .doc(stepId)
        .delete();
  }

  // Xóa nguyên liệu khỏi món
  Future<void> deleteDishIngredient({
    required String dishId,
    required String ingredientId,
  }) async {
    await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('dish_ingredients')
        .doc(ingredientId)
        .delete();
  }

  // Thay thế toàn bộ bước chế biến của 1 món
  Future<void> replaceAllRecipeSteps(
    String dishId,
    List<RecipeStepModel> newSteps,
  ) async {
    final snapshot = await _firestore
        .collection('dishes')
        .doc(dishId)
        .collection('recipe_steps')
        .get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }

    for (int i = 0; i < newSteps.length; i++) {
      final s = newSteps[i];
      await addRecipeStep(
        dishId: dishId,
        stepNumber: i + 1,
        title: s.title,
        description: s.description,
        image: s.image,
        timeMinutes: s.timeMinutes,
        proTip: s.proTip,
      );
    }
  }

  // ── HISTORY ────────────────────────────────────────────────────────────

  // Ghi lại lịch sử chỉnh sửa món ăn
  Future<void> logDishHistory({
    required String dishId,
    required String userId,
    required String userName,
    required String action,
    required String description,
  }) async {
    final history = DishHistoryModel(
      id: '',
      dishId: dishId,
      userId: userId,
      userName: userName,
      action: action,
      description: description,
    );
    await _firestore.collection('dish_histories').add(history.toFirestore());
  }
}
