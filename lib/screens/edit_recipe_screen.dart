import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';
import '../services/recipe_service.dart';
import '../services/ingredient_service.dart';
import '../models/recipe_model.dart';
import '../models/ingredient_model.dart';
import '../models/dish_ingredient_model.dart';

class EditRecipeScreen extends StatefulWidget {
  const EditRecipeScreen({super.key});

  @override
  State<EditRecipeScreen> createState() => _EditRecipeScreenState();
}

class _EditRecipeScreenState extends State<EditRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;

  final CloudinaryService _cloudinaryService = CloudinaryService();
  final RecipeService _recipeService = RecipeService();
  final IngredientService _ingredientService = IngredientService();

  RecipeModel? _recipe;
  Uint8List? _selectedImageBytes;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSaving = false;
  bool _isInitialized = false;

  List<DishIngredientModel> _existingIngredients = [];
  final List<Map<String, dynamic>> _newIngredients = [];
  final Set<String> _toDeleteIngredientIds = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _recipe = ModalRoute.of(context)?.settings.arguments as RecipeModel?;
      if (_recipe != null) {
        _nameController = TextEditingController(text: _recipe!.name);
        _descriptionController = TextEditingController(text: _recipe!.description);
        _uploadedImageUrl = _recipe!.thumbnail;
        _loadExistingIngredients();
      }
      _isInitialized = true;
    }
  }

  Future<void> _loadExistingIngredients() async {
    if (_recipe == null) return;
    _recipeService.getRecipeIngredients(_recipe!.id).first.then((list) {
      if (!mounted) return;
      setState(() => _existingIngredients = list);
    });
  }

  @override
  void dispose() {
    if (_isInitialized) {
      _nameController.dispose();
      _descriptionController.dispose();
      for (var item in _newIngredients) {
        (item['qtyController'] as TextEditingController).dispose();
        (item['unitController'] as TextEditingController).dispose();
      }
    }
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final xfile = await _cloudinaryService.pickImage();
    if (xfile == null) return;

    final bytes = await xfile.readAsBytes();
    setState(() {
      _selectedImageBytes = bytes;
      _isUploading = true;
    });

    final url = await _cloudinaryService.uploadImageWithApiKey(xfile, folderName: "unatoto_recipes");

    setState(() {
      _isUploading = false;
      _uploadedImageUrl = url;
    });

    if (url != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đổi ảnh công thức thành công!'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  Future<void> _updateRecipe() async {
    if (!_formKey.currentState!.validate() || _recipe == null) return;

    setState(() => _isSaving = true);

    try {
      final updated = RecipeModel(
        id: _recipe!.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        thumbnail: _uploadedImageUrl ?? '',
        isActive: _recipe!.isActive,
        createdBy: _recipe!.createdBy,
        createdAt: _recipe!.createdAt,
      );

      await _recipeService.updateRecipe(updated);

      // Thêm nguyên liệu mới
      for (final item in _newIngredients) {
        final ing = item['ingredient'] as IngredientModel;
        final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 1.0;
        final unit = (item['unitController'] as TextEditingController).text.trim();
        await _recipeService.addRecipeIngredient(
          recipeId: _recipe!.id,
          ingredientId: ing.id,
          ingredientName: ing.name,
          ingredientImage: ing.image,
          quantity: qty,
          unit: unit.isEmpty ? 'g' : unit,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật công thức thành công!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _openAddIngredientDialog() {
    const primaryColor = Color(0xFFFF6B00);
    int selectedTab = 0;
    String? selectedIngredientId;
    String? selectedRecipeId;
    IngredientModel? pickedIngredient;
    RecipeModel? pickedRecipe;
    final qtyCtrl = TextEditingController(text: '100');
    final unitCtrl = TextEditingController(text: 'g');

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.add_circle_outline, color: primaryColor),
              SizedBox(width: 8),
              Text('Thêm Thành Phần', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setDialogState(() {
                            selectedTab = 0;
                            selectedRecipeId = null;
                            pickedRecipe = null;
                            unitCtrl.text = 'g';
                            qtyCtrl.text = '100';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: selectedTab == 0 ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '🥬 Nguyên liệu thô',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: selectedTab == 0 ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                                color: selectedTab == 0 ? primaryColor : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setDialogState(() {
                            selectedTab = 1;
                            selectedIngredientId = null;
                            pickedIngredient = null;
                            unitCtrl.text = 'phần';
                            qtyCtrl.text = '1';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: selectedTab == 1 ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '📖 Công thức',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: selectedTab == 1 ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                                color: selectedTab == 1 ? primaryColor : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (selectedTab == 0)
                  StreamBuilder<List<IngredientModel>>(
                    stream: _ingredientService.getIngredients(),
                    builder: (context, snapshot) {
                      final ingredients = snapshot.data ?? [];
                      if (ingredients.isEmpty) return const Text('Chưa có nguyên liệu thô.');
                      final validValue = ingredients.any((i) => i.id == selectedIngredientId) ? selectedIngredientId : null;
                      return DropdownButtonFormField<String>(
                        value: validValue,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Chọn Nguyên liệu thô *',
                          filled: true,
                          fillColor: const Color(0xFFF3F4F5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        items: ingredients.map((i) => DropdownMenuItem<String>(value: i.id, child: Text(i.displaySpecification))).toList(),
                        onChanged: (val) {
                          setDialogState(() {
                            selectedIngredientId = val;
                            if (val != null) {
                              pickedIngredient = ingredients.firstWhere((i) => i.id == val);
                              if (pickedIngredient!.unit.isNotEmpty) unitCtrl.text = pickedIngredient!.unit;
                            }
                          });
                        },
                      );
                    },
                  )
                else
                  StreamBuilder<List<RecipeModel>>(
                    stream: _recipeService.getAllRecipes(),
                    builder: (context, snapshot) {
                      final recipes = snapshot.data ?? [];
                      if (recipes.isEmpty) return const Text('Chưa có công thức nào.');
                      final validValue = recipes.any((r) => r.id == selectedRecipeId) ? selectedRecipeId : null;
                      return DropdownButtonFormField<String>(
                        value: validValue,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Chọn Công thức *',
                          filled: true,
                          fillColor: const Color(0xFFF3F4F5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        items: recipes.map((r) => DropdownMenuItem<String>(value: r.id, child: Text('[Công thức] ${r.name}'))).toList(),
                        onChanged: (val) {
                          setDialogState(() {
                            selectedRecipeId = val;
                            if (val != null) pickedRecipe = recipes.firstWhere((r) => r.id == val);
                          });
                        },
                      );
                    },
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Số lượng',
                          filled: true,
                          fillColor: const Color(0xFFF3F4F5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: InputDecoration(
                          labelText: 'Đơn vị',
                          filled: true,
                          fillColor: const Color(0xFFF3F4F5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (selectedTab == 0) {
                  if (pickedIngredient == null) return;
                  setState(() {
                    _newIngredients.add({
                      'ingredient': pickedIngredient,
                      'qtyController': TextEditingController(text: qtyCtrl.text),
                      'unitController': TextEditingController(text: unitCtrl.text),
                    });
                  });
                } else {
                  if (pickedRecipe == null) return;
                  final adapted = IngredientModel(
                    id: pickedRecipe!.id,
                    name: '[Công thức] ${pickedRecipe!.name}',
                    unit: unitCtrl.text.trim().isEmpty ? 'phần' : unitCtrl.text.trim(),
                    image: pickedRecipe!.thumbnail,
                  );
                  setState(() {
                    _newIngredients.add({
                      'ingredient': adapted,
                      'qtyController': TextEditingController(text: qtyCtrl.text),
                      'unitController': TextEditingController(text: unitCtrl.text.isEmpty ? 'phần' : unitCtrl.text),
                    });
                  });
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('THÊM VÀO CÔNG THỨC'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);

    if (_recipe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chỉnh Sửa Công Thức')),
        body: const Center(child: Text('Không tìm thấy thông tin công thức')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Chỉnh Sửa Công Thức: ${_recipe!.name}'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF191C1D),
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/home');
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _pickAndUploadImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _isUploading
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              CircularProgressIndicator(color: primaryColor),
                              SizedBox(height: 12),
                              Text('Đang upload ảnh mới...'),
                            ],
                          ),
                        )
                      : _selectedImageBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
                            )
                          : (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty)
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(_uploadedImageUrl!, fit: BoxFit.cover),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.cloud_upload_outlined, size: 50, color: primaryColor),
                                    SizedBox(height: 8),
                                    Text('Bấm để đổi ảnh công thức', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                ),
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _nameController,
                validator: (val) => val == null || val.isEmpty ? 'Vui lòng nhập tên công thức' : null,
                decoration: InputDecoration(
                  labelText: 'Tên công thức *',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Mô tả công thức',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 24),

              // Thành phần
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Danh Sách Thành Phần', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        TextButton.icon(
                          onPressed: _openAddIngredientDialog,
                          icon: const Icon(Icons.add, size: 16, color: primaryColor),
                          label: const Text('+ Thêm', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._existingIngredients.map((ing) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Text(ing.ingredientName, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const Spacer(),
                            Text('${ing.quantity} ${ing.unit}', style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      );
                    }),
                    ..._newIngredients.map((item) {
                      final IngredientModel ing = item['ingredient'];
                      final qtyCtrl = item['qtyController'] as TextEditingController;
                      final unitCtrl = item['unitController'] as TextEditingController;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Text(ing.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const Spacer(),
                            Text('${qtyCtrl.text} ${unitCtrl.text}', style: const TextStyle(color: Colors.green)),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _updateRecipe,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('CẬP NHẬT CÔNG THỨC', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
