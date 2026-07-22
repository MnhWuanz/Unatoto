import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/recipe_model.dart';
import '../models/recipe_step_model.dart';
import '../models/dish_ingredient_model.dart';

class RecipeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Lấy tất cả công thức từ collection 'recipes'
  Stream<List<RecipeModel>> getAllRecipes() {
    return _firestore.collection('recipes').snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => RecipeModel.fromFirestore(doc)).toList();
      list.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  // Lấy 1 công thức theo ID
  Future<RecipeModel?> getRecipeById(String recipeId) async {
    final doc = await _firestore.collection('recipes').doc(recipeId).get();
    if (!doc.exists) return null;
    return RecipeModel.fromFirestore(doc);
  }

  // Thêm công thức mới
  Future<String> addRecipe(RecipeModel recipe) async {
    final doc = await _firestore.collection('recipes').add(recipe.toFirestore());
    return doc.id;
  }

  // Cập nhật công thức
  Future<void> updateRecipe(RecipeModel recipe) async {
    await _firestore.collection('recipes').doc(recipe.id).update(recipe.toFirestore());
  }

  // Xóa công thức
  Future<void> deleteRecipe(String recipeId) async {
    await _firestore.collection('recipes').doc(recipeId).delete();
  }

  // Lấy danh sách các bước chế biến của 1 công thức
  Stream<List<RecipeStepModel>> getRecipeSteps(String recipeId) {
    return _firestore
        .collection('recipes')
        .doc(recipeId)
        .collection('recipe_steps')
        .orderBy('step_number', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => RecipeStepModel.fromFirestore(doc)).toList());
  }

  // Thêm bước chế biến cho 1 công thức
  Future<String> addRecipeStep({
    required String recipeId,
    required int stepNumber,
    required String title,
    String description = '',
    String image = '',
    int timeMinutes = 0,
    String proTip = '',
  }) async {
    final doc = await _firestore
        .collection('recipes')
        .doc(recipeId)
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

  // Lấy danh sách nguyên liệu của 1 công thức
  Stream<List<DishIngredientModel>> getRecipeIngredients(String recipeId) {
    return _firestore
        .collection('recipes')
        .doc(recipeId)
        .collection('recipe_ingredients')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => DishIngredientModel.fromFirestore(doc)).toList());
  }

  // Thêm nguyên liệu cho 1 công thức
  Future<String> addRecipeIngredient({
    required String recipeId,
    required String ingredientId,
    required String ingredientName,
    String ingredientImage = '',
    required double quantity,
    required String unit,
  }) async {
    final doc = await _firestore
        .collection('recipes')
        .doc(recipeId)
        .collection('recipe_ingredients')
        .add({
      'ingredient_id': ingredientId,
      'ingredient_name': ingredientName,
      'ingredient_image': ingredientImage,
      'quantity': quantity,
      'unit': unit,
    });
    return doc.id;
  }

  // Khởi tạo công thức mẫu nếu database recipes rỗng
  Future<void> seedDefaultRecipes() async {
    final existing = await _firestore.collection('recipes').limit(1).get();
    if (existing.docs.isEmpty) {
      final defaultRecipes = [
        {
          'name': 'Sốt Unagi Tare Truyền Thống',
          'description': 'Công thức sốt ướp lươn chuẩn vị Unatoto Nhật Bản.',
          'thumbnail': 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=600',
          'is_active': true,
          'created_by': 'admin',
          'created_at': FieldValue.serverTimestamp(),
        },
        {
          'name': 'Sashimi Cá Hồi Chuẩn Bị',
          'description': 'Quy trình lọc da, phi lê và thái lát cá hồi tươi.',
          'thumbnail': 'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?w=600',
          'is_active': true,
          'created_by': 'admin',
          'created_at': FieldValue.serverTimestamp(),
        },
      ];

      for (final r in defaultRecipes) {
        await _firestore.collection('recipes').add(r);
      }
    }
  }
}
