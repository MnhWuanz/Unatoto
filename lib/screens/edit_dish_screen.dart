import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';
import '../services/dish_service.dart';
import '../services/area_service.dart';
import '../services/ingredient_service.dart';
import '../services/recipe_service.dart';
import '../models/dish_model.dart';
import '../models/area_model.dart';
import '../models/ingredient_model.dart';
import '../models/recipe_model.dart';
import '../models/dish_ingredient_model.dart';

class EditDishScreen extends StatefulWidget {
  const EditDishScreen({super.key});

  @override
  State<EditDishScreen> createState() => _EditDishScreenState();
}

class _EditDishScreenState extends State<EditDishScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _prepTimeController;

  final CloudinaryService _cloudinaryService = CloudinaryService();
  final DishService _dishService = DishService();
  final AreaService _areaService = AreaService();
  final IngredientService _ingredientService = IngredientService();

  DishModel? _dish;
  Uint8List? _selectedImageBytes;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSaving = false;
  bool _isActive = true;

  final Map<String, bool> _areaSelections = {};
  List<AreaModel> _areas = [];
  bool _isInitialized = false;

  // Danh sách nguyên liệu đã được tải từ Firestore
  List<DishIngredientModel> _existingIngredients = [];
  // Danh sách nguyên liệu mới thêm trong phiên này (chưa lưu)
  final List<Map<String, dynamic>> _newIngredients = [];
  // Danh sách ID nguyên liệu cần xóa
  final Set<String> _toDeleteIngredientIds = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _dish = ModalRoute.of(context)?.settings.arguments as DishModel?;
      if (_dish != null) {
        _nameController = TextEditingController(text: _dish!.name);
        _descriptionController = TextEditingController(text: _dish!.description);
        _prepTimeController = TextEditingController(text: '${_dish!.prepTimeMinutes}');
        _uploadedImageUrl = _dish!.thumbnail;
        _isActive = _dish!.isActive;
        _loadAreas();
      }
      _isInitialized = true;
      if (_dish != null) {
        _loadExistingIngredients();
      }
    }
  }

  Future<void> _loadAreas() async {
    _areaService.getAreas().first.then((areas) {
      if (!mounted) return;
      setState(() {
        _areas = areas;
        for (final area in areas) {
          _areaSelections[area.id] = _dish?.areaIds.contains(area.id) ?? false;
        }
      });
    });
  }

  Future<void> _loadExistingIngredients() async {
    _dishService.getDishIngredients(_dish!.id).first.then((list) {
      if (!mounted) return;
      setState(() => _existingIngredients = list);
    });
  }

  Future<void> _pickAndUploadImage() async {
    final xfile = await _cloudinaryService.pickImage();
    if (xfile == null) return;

    final bytes = await xfile.readAsBytes();
    setState(() {
      _selectedImageBytes = bytes;
      _isUploading = true;
    });

    final url = await _cloudinaryService.uploadImageWithApiKey(xfile, folderName: "unatoto_dishes");

    setState(() {
      _isUploading = false;
      _uploadedImageUrl = url;
    });

    if (url != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật ảnh Cloudinary thành công!'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  Future<void> _updateDish() async {
    if (!_formKey.currentState!.validate() || _dish == null) return;

    final selectedAreas = _areaSelections.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    if (selectedAreas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 Khu vực chế biến')),
      );
      return;
    }

    final prepMin = int.tryParse(_prepTimeController.text.trim()) ?? 15;

    setState(() => _isSaving = true);

    try {
      await _dishService.updateDish(
        dishId: _dish!.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        thumbnail: _uploadedImageUrl ?? '',
        isActive: _isActive,
        prepTimeMinutes: prepMin,
        areaIds: selectedAreas,
        updatedBy: 'Admin (Quản trị viên)',
      );

      // Xóa những nguyên liệu được đánh dấu xóa
      for (final id in _toDeleteIngredientIds) {
        await _dishService.deleteDishIngredient(
          dishId: _dish!.id,
          ingredientId: id,
        );
      }

      // Thêm nguyên liệu mới
      for (final item in _newIngredients) {
        final ing = item['ingredient'] as IngredientModel;
        final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 1.0;
        final unit = (item['unitController'] as TextEditingController).text.trim();
        await _dishService.addDishIngredient(
          dishId: _dish!.id,
          ingredientId: ing.id,
          ingredientName: ing.name,
          ingredientImage: ing.image,
          quantity: qty,
          unit: unit,
        );
      }

      await _dishService.logDishHistory(
        dishId: _dish!.id,
        userId: 'admin',
        userName: 'Admin',
        action: 'Cập nhật món ăn',
        description: 'Cập nhật thông tin, nguyên liệu cho ${_nameController.text.trim()}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật món ăn thành công!'),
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

  // Mở dialog thêm nguyên liệu mới từ thư viện
  void _openAddIngredientDialog() {
    const primaryColor = Color(0xFFFF6B00);
    final RecipeService recipeService = RecipeService();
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
              Text('Thêm Nguyên Liệu', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tab: Nguyên liệu thô vs Công thức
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
                      if (ingredients.isEmpty) return const Text('Chưa có nguyên liệu nào.');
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
                    stream: recipeService.getAllRecipes(),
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
              child: const Text('THÊMM VÀO MÓN'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);

    if (_dish == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chỉnh Sửa Món')),
        body: const Center(child: Text('Không tìm thấy thông tin món')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Chỉnh Sửa: ${_dish!.name}'),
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
              // Image Picker Area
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
                              Text('Đang upload ảnh mới lên Cloudinary...'),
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
                                    Text('Bấm để đổi ảnh món ăn', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                ),
              ),
              const SizedBox(height: 24),

              // Inputs
              TextFormField(
                controller: _nameController,
                validator: (val) => val == null || val.isEmpty ? 'Vui lòng nhập tên món' : null,
                decoration: InputDecoration(
                  labelText: 'Tên món ăn *',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _prepTimeController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Thời gian chế biến (phút) *',
                  prefixIcon: const Icon(Icons.timer_outlined, color: primaryColor),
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
                  labelText: 'Mô tả ngắn món ăn',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 24),

              // Area Selection Checkboxes
              const Text(
                'Quầy / Khu Vực Chế Biến (Có thể chọn từ nhiều quầy khác nhau) *:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),

              _areas.isEmpty
                  ? Center(child: CircularProgressIndicator(color: primaryColor))
                  : Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        children: _areas.where((area) => area.name != 'Công thức').map((area) {
                          return CheckboxListTile(
                            activeColor: primaryColor,
                            title: Text(area.name),
                            value: _areaSelections[area.id] ?? false,
                            onChanged: (bool? val) {
                              setState(() {
                                _areaSelections[area.id] = val ?? false;
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
              const SizedBox(height: 16),

              // Trạng thái thực đơn
              SwitchListTile(
                activeTrackColor: primaryColor.withAlpha(200),
                title: const Text('Trạng thái thực đơn', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(_isActive ? 'Đang phục vụ' : 'Tạm ngưng'),
                value: _isActive,
                onChanged: (val) => setState(() => _isActive = val),
              ),
              const SizedBox(height: 30),

              // ────────────────────────────────────────
              // SECTION: DANH SÁCH NGUYÊN LIỆU
              // ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Danh Sách Nguyên Liệu',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                        ),
                        TextButton.icon(
                          onPressed: _openAddIngredientDialog,
                          icon: const Icon(Icons.add, size: 16, color: primaryColor),
                          label: const Text('+ Thêm', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Nguyên liệu hiện có (tải từ Firestore)
                    if (_existingIngredients.isEmpty && _newIngredients.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text(
                            'Chưa có nguyên liệu nào.\nBấm "+ Thêm" để bổ sung!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      )
                    else ...[
                      // Nguyên liệu cũ từ Firestore
                      ..._existingIngredients
                          .where((ing) => !_toDeleteIngredientIds.contains(ing.id))
                          .map((ing) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: ing.ingredientImage.isNotEmpty
                                    ? Image.network(ing.ingredientImage, width: 36, height: 36, fit: BoxFit.cover)
                                    : Container(
                                        width: 36,
                                        height: 36,
                                        color: primaryColor.withAlpha(20),
                                        child: const Icon(Icons.eco, color: primaryColor, size: 18),
                                      ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ing.ingredientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    Text('${ing.quantity} ${ing.unit}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                tooltip: 'Xóa',
                                onPressed: () {
                                  setState(() => _toDeleteIngredientIds.add(ing.id));
                                },
                              ),
                            ],
                          ),
                        );
                      }),

                      // Nguyên liệu mới thêm trong phiên này
                      ..._newIngredients.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final IngredientModel ing = item['ingredient'];
                        final TextEditingController qtyCtrl = item['qtyController'];
                        final TextEditingController unitCtrl = item['unitController'];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: ing.image.isNotEmpty
                                    ? Image.network(ing.image, width: 36, height: 36, fit: BoxFit.cover)
                                    : Container(
                                        width: 36,
                                        height: 36,
                                        color: Colors.green.withAlpha(30),
                                        child: const Icon(Icons.eco, color: Colors.green, size: 18),
                                      ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ing.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    const Text('Mới thêm', style: TextStyle(color: Colors.green, fontSize: 10)),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 55,
                                child: TextField(
                                  controller: qtyCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              SizedBox(
                                width: 45,
                                child: TextField(
                                  controller: unitCtrl,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                onPressed: () {
                                  setState(() => _newIngredients.removeAt(idx));
                                },
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _updateDish,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: primaryColor.withAlpha(128),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          'CẬP NHẬT MÓN ĂN',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
