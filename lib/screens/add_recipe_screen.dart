import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';
import '../services/recipe_service.dart';
import '../services/ingredient_service.dart';
import '../models/recipe_model.dart';
import '../models/ingredient_model.dart';
import '../models/recipe_step_model.dart';

class AddRecipeScreen extends StatefulWidget {
  const AddRecipeScreen({super.key});

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  final CloudinaryService _cloudinaryService = CloudinaryService();
  final RecipeService _recipeService = RecipeService();
  final IngredientService _ingredientService = IngredientService();

  Uint8List? _selectedImageBytes;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSaving = false;

  // Danh sách thành phần chọn từ thư viện (Nguyên liệu thô / Công thức khác)
  final List<Map<String, dynamic>> _addedIngredients = [];

  // Danh sách bước chế biến nháp
  final List<RecipeStepModel> _draftRecipeSteps = [];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    for (var item in _addedIngredients) {
      (item['qtyController'] as TextEditingController).dispose();
      (item['unitController'] as TextEditingController).dispose();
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
          content: Text('Upload ảnh công thức thành công!'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  // Dialog tìm & chọn Nguyên liệu / Công thức từ Thư viện
  void _openSearchLibraryDialog() {
    const primaryColor = Color(0xFFFF6B00);
    int selectedTab = 0; // 0: Nguyên liệu thô, 1: Công thức
    String? selectedIngredientId;
    String? selectedRecipeId;
    IngredientModel? pickedIngredient;
    RecipeModel? pickedRecipe;
    final qtyCtrl = TextEditingController(text: '100');
    final unitCtrl = TextEditingController(text: 'g');

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.inventory_2_outlined, color: primaryColor),
                  SizedBox(width: 8),
                  Text('Chọn Thành Phần Chế Biến', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tab Selector: Nguyên Liệu Thô vs Công Thức
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setDialogState(() {
                                  selectedTab = 0;
                                  selectedRecipeId = null;
                                  pickedRecipe = null;
                                  unitCtrl.text = 'g';
                                  qtyCtrl.text = '100';
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: selectedTab == 0 ? Colors.white : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: selectedTab == 0
                                      ? [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 4)]
                                      : [],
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
                            child: InkWell(
                              onTap: () {
                                setDialogState(() {
                                  selectedTab = 1;
                                  selectedIngredientId = null;
                                  pickedIngredient = null;
                                  unitCtrl.text = 'phần';
                                  qtyCtrl.text = '1';
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: selectedTab == 1 ? Colors.white : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: selectedTab == 1
                                      ? [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 4)]
                                      : [],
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

                    // STREAM / DROPDOWN THEO TAB
                    if (selectedTab == 0) ...[
                      StreamBuilder<List<IngredientModel>>(
                        stream: _ingredientService.getIngredients(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator(color: primaryColor));
                          }
                          final ingredients = snapshot.data ?? [];
                          if (ingredients.isEmpty) {
                            return const Text('Chưa có nguyên liệu thô nào trong hệ thống.');
                          }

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
                            items: ingredients.map((ing) {
                              return DropdownMenuItem<String>(
                                value: ing.id,
                                child: Text(ing.displaySpecification),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setDialogState(() {
                                selectedIngredientId = val;
                                if (val != null) {
                                  pickedIngredient = ingredients.firstWhere((i) => i.id == val);
                                  if (pickedIngredient!.unit.isNotEmpty) {
                                    unitCtrl.text = pickedIngredient!.unit;
                                  }
                                }
                              });
                            },
                          );
                        },
                      ),
                    ] else ...[
                      StreamBuilder<List<RecipeModel>>(
                        stream: _recipeService.getAllRecipes(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator(color: primaryColor));
                          }
                          final recipes = snapshot.data ?? [];
                          if (recipes.isEmpty) {
                            return const Text('Chưa có công thức nào trong hệ thống.');
                          }

                          final validValue = recipes.any((r) => r.id == selectedRecipeId) ? selectedRecipeId : null;

                          return DropdownButtonFormField<String>(
                            value: validValue,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Chọn Công thức bán thành phẩm *',
                              filled: true,
                              fillColor: const Color(0xFFF3F4F5),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            ),
                            items: recipes.map((rec) {
                              return DropdownMenuItem<String>(
                                value: rec.id,
                                child: Text('[Công thức] ${rec.name}'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setDialogState(() {
                                selectedRecipeId = val;
                                if (val != null) {
                                  pickedRecipe = recipes.firstWhere((r) => r.id == val);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ],

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Số lượng / Định lượng',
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
                              labelText: 'Đơn vị tính',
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
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
                ),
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
                        _addedIngredients.add({
                          'ingredient': pickedIngredient,
                          'qtyController': TextEditingController(text: qtyCtrl.text.trim()),
                          'unitController': TextEditingController(text: unitCtrl.text.trim()),
                        });
                      });
                    } else {
                      if (pickedRecipe == null) return;
                      final ingAdapter = IngredientModel(
                        id: pickedRecipe!.id,
                        name: '[Công thức] ${pickedRecipe!.name}',
                        unit: unitCtrl.text.trim().isEmpty ? 'phần' : unitCtrl.text.trim(),
                        image: pickedRecipe!.thumbnail,
                      );
                      setState(() {
                        _addedIngredients.add({
                          'ingredient': ingAdapter,
                          'qtyController': TextEditingController(text: qtyCtrl.text.trim()),
                          'unitController': TextEditingController(text: unitCtrl.text.trim().isEmpty ? 'phần' : unitCtrl.text.trim()),
                        });
                      });
                    }
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('THÊM VÀO CÔNG THỨC'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Dialog Chỉnh sửa Định lượng / Đơn vị
  void _openEditIngredientDialog(int index) {
    const primaryColor = Color(0xFFFF6B00);
    final item = _addedIngredients[index];
    final IngredientModel ing = item['ingredient'];
    final qtyCtrl = TextEditingController(text: (item['qtyController'] as TextEditingController).text);
    final unitCtrl = TextEditingController(text: (item['unitController'] as TextEditingController).text);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.edit_note_rounded, color: primaryColor),
              SizedBox(width: 8),
              Text('Chỉnh Sửa Thành Phần', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ing.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Số lượng / Định lượng',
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
                        labelText: 'Đơn vị tính',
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                setState(() {
                  (item['qtyController'] as TextEditingController).text = qtyCtrl.text.trim();
                  (item['unitController'] as TextEditingController).text = unitCtrl.text.trim();
                });
                Navigator.pop(dialogContext);
              },
              child: const Text('CẬP NHẬT'),
            ),
          ],
        );
      },
    );
  }

  // Lưu công thức vào Firebase Firestore
  Future<void> _saveRecipe() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final newRecipe = RecipeModel(
        id: '',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        thumbnail: _uploadedImageUrl ?? '',
        isActive: true,
        createdBy: 'admin',
      );

      final recipeId = await _recipeService.addRecipe(newRecipe);

      // Lưu danh sách thành phần
      for (final item in _addedIngredients) {
        final IngredientModel ing = item['ingredient'];
        final String qtyStr = (item['qtyController'] as TextEditingController).text.trim();
        final String unitStr = (item['unitController'] as TextEditingController).text.trim();
        final double qty = double.tryParse(qtyStr) ?? 1;

        await _recipeService.addRecipeIngredient(
          recipeId: recipeId,
          ingredientId: ing.id,
          ingredientName: ing.name,
          ingredientImage: ing.image,
          quantity: qty,
          unit: unitStr.isEmpty ? 'g' : unitStr,
        );
      }

      // Lưu các bước chế biến nháp
      for (final step in _draftRecipeSteps) {
        await _recipeService.addRecipeStep(
          recipeId: recipeId,
          stepNumber: step.stepNumber,
          title: step.title,
          description: step.description,
          image: step.image,
          timeMinutes: step.timeMinutes,
          proTip: step.proTip,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã tạo công thức mới thành công!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tạo công thức: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Thêm Công Thức Chế Biến Mới', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // IMAGE UPLOAD AREA
                  GestureDetector(
                    onTap: _pickAndUploadImage,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 10, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: _isUploading
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  CircularProgressIndicator(color: primaryColor),
                                  SizedBox(height: 12),
                                  Text('Đang upload ảnh lên Cloudinary...'),
                                ],
                              ),
                            )
                          : _selectedImageBytes != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.memory(_selectedImageBytes!, fit: BoxFit.cover, width: double.infinity),
                                )
                              : (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty)
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.network(_uploadedImageUrl!, fit: BoxFit.cover, width: double.infinity),
                                    )
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: const [
                                        Icon(Icons.add_a_photo_outlined, size: 48, color: primaryColor),
                                        SizedBox(height: 8),
                                        Text(
                                          'Tải ảnh đại diện công thức',
                                          style: TextStyle(color: Color(0xFF191C1D), fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Bấm vào đây để tải ảnh từ máy tính (Tự động upload Cloudinary)',
                                          style: TextStyle(color: Colors.grey, fontSize: 12),
                                        ),
                                      ],
                                    ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // INPUT FORM CARD
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Thông Tin Công Thức',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _nameController,
                          validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập tên công thức' : null,
                          decoration: InputDecoration(
                            labelText: 'Tên công thức * (VD: Sốt Unagi Tare, Sashimi Cá Hồi Sơ Chế)',
                            prefixIcon: const Icon(Icons.auto_stories_outlined, color: primaryColor),
                            filled: true,
                            fillColor: const Color(0xFFF8F9FA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Mô tả ngắn công thức chế biến',
                            prefixIcon: const Icon(Icons.description_outlined, color: Colors.grey),
                            filled: true,
                            fillColor: const Color(0xFFF8F9FA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // SECTION: THÀNH PHẦN CHẾ BIẾN (NGUYÊN LIỆU)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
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
                              'Thành Phần & Định Lượng',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                            ),
                            ElevatedButton.icon(
                              onPressed: _openSearchLibraryDialog,
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Thêm Thành Phần'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        if (_addedIngredients.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Center(
                              child: Text(
                                'Chưa có thành phần nào cho công thức này.\nBấm "+ Thêm Thành Phần" để chọn nguyên liệu thô hoặc công thức khác.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _addedIngredients.length,
                            separatorBuilder: (ctx, i) => const Divider(height: 12),
                            itemBuilder: (context, index) {
                              final item = _addedIngredients[index];
                              final IngredientModel ing = item['ingredient'];
                              final qtyCtrl = item['qtyController'] as TextEditingController;
                              final unitCtrl = item['unitController'] as TextEditingController;

                              return Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: ing.image.isNotEmpty
                                        ? Image.network(ing.image, width: 44, height: 44, fit: BoxFit.cover)
                                        : Container(
                                            width: 44,
                                            height: 44,
                                            color: const Color(0xFFFFF3EC),
                                            child: const Icon(Icons.eco, color: primaryColor),
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ing.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                        Text(
                                          'Định lượng: ${qtyCtrl.text} ${unitCtrl.text}',
                                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                                    onPressed: () => _openEditIngredientDialog(index),
                                    tooltip: 'Sửa định lượng',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                    onPressed: () {
                                      setState(() {
                                        _addedIngredients.removeAt(index);
                                      });
                                    },
                                    tooltip: 'Xóa thành phần',
                                  ),
                                ],
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // SECTION: QUY TRÌNH HƯỚNG DẪN CHẾ BIẾN
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Quy Trình Hướng Dẫn Chế Biến',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                        ),
                        const SizedBox(height: 14),

                        InkWell(
                          onTap: () async {
                            final result = await Navigator.pushNamed(
                              context,
                              '/recipe-step-editor',
                              arguments: {
                                'dishName': _nameController.text.isEmpty ? 'Công Thức Mới' : _nameController.text,
                                'steps': _draftRecipeSteps,
                              },
                            );

                            if (result is List<RecipeStepModel>) {
                              setState(() {
                                _draftRecipeSteps.clear();
                                _draftRecipeSteps.addAll(result);
                              });
                            }
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3EC),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: primaryColor.withAlpha(80)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.menu_book_rounded, color: primaryColor, size: 24),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _draftRecipeSteps.isEmpty
                                            ? 'Bấm để soạn các bước quy trình chế biến'
                                            : 'Đã có ${_draftRecipeSteps.length} bước quy trình chế biến',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: primaryColor, fontSize: 14),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Thêm tiêu đề, mô tả chi tiết, thời gian và ảnh minh họa cho từng bước',
                                        style: TextStyle(color: Colors.grey, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios_rounded, color: primaryColor, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // SAVE BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveRecipe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: primaryColor.withAlpha(128),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 2,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text(
                              'LƯU CÔNG THỨC MỚI',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
