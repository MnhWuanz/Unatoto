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
import '../models/recipe_step_model.dart';

class AddDishScreen extends StatefulWidget {
  const AddDishScreen({super.key});

  @override
  State<AddDishScreen> createState() => _AddDishScreenState();
}

class _AddDishScreenState extends State<AddDishScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _prepTimeController = TextEditingController(text: '15'); // Thời gian chế biến (phút)

  final CloudinaryService _cloudinaryService = CloudinaryService();
  final DishService _dishService = DishService();
  final AreaService _areaService = AreaService();
  final IngredientService _ingredientService = IngredientService();

  Uint8List? _selectedImageBytes;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSaving = false;
  bool _isActive = true; // Trạng thái món: Đang phục vụ / Tạm ngưng

  final Set<String> _selectedAreaIds = {};
  List<AreaModel> _areas = [];

  // Danh sách nguyên liệu chọn từ Thư viện
  final List<Map<String, dynamic>> _addedIngredients = [];

  // Danh sách bước chế biến nháp
  final List<RecipeStepModel> _draftRecipeSteps = [];

  @override
  void initState() {
    super.initState();
    _loadAreas();
  }

  Future<void> _loadAreas() async {
    _areaService.getAreas().first.then((areas) {
      if (!mounted) return;
      setState(() {
        _areas = areas;
        final cookingAreas = areas.where((a) => a.name != 'Công thức').toList();
        if (cookingAreas.isNotEmpty && _selectedAreaIds.isEmpty) {
          _selectedAreaIds.add(cookingAreas.first.id);
        }
      });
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
          content: Text('Upload ảnh món ăn thành công!'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  // Dialog tìm & chọn Nguyên liệu / Công thức từ Thư viện (Đã khắc phục hoàn toàn lỗi Dropdown Assertion)
  void _openSearchLibraryDialog() {
    const primaryColor = Color(0xFFFF6B00);
    final RecipeService recipeService = RecipeService();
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
              title: Row(
                children: const [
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

                    if (selectedTab == 0)
                      StreamBuilder<List<IngredientModel>>(
                        stream: _ingredientService.getIngredients(),
                        builder: (context, snapshot) {
                          final ingredients = snapshot.data ?? [];
                          if (ingredients.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Chưa có nguyên liệu nào trong hệ thống.'),
                            );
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
                            items: ingredients.map((item) {
                              return DropdownMenuItem<String>(
                                value: item.id,
                                child: Text(item.displaySpecification),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setDialogState(() {
                                selectedIngredientId = val;
                                if (val != null) {
                                  final found = ingredients.firstWhere((i) => i.id == val);
                                  pickedIngredient = found;
                                  if (found.unit.isNotEmpty) {
                                    unitCtrl.text = found.unit;
                                  }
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
                          if (recipes.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Chưa có công thức nào trong CSDL.'),
                            );
                          }

                          final validValue = recipes.any((r) => r.id == selectedRecipeId) ? selectedRecipeId : null;

                          return DropdownButtonFormField<String>(
                            value: validValue,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Chọn Bán thành phẩm / Công thức *',
                              filled: true,
                              fillColor: const Color(0xFFF3F4F5),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            ),
                            items: recipes.map((item) {
                              return DropdownMenuItem<String>(
                                value: item.id,
                                child: Text('[Công thức] ${item.name}'),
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
                  child: const Text('THÊM VÀO MÓN'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Dialog Chỉnh sửa Định lượng / Đơn vị cho thành phần đã chọn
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
          title: Row(
            children: const [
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

  // Lưu món ăn vào Firebase Firestore
  Future<void> _saveDish() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAreaIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 Quầy chế biến')),
      );
      return;
    }

    final prepMin = int.tryParse(_prepTimeController.text.trim()) ?? 15;

    setState(() => _isSaving = true);

    try {
      final newDish = DishModel(
        id: '',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        thumbnail: _uploadedImageUrl ?? '',
        isActive: _isActive,
        prepTimeMinutes: prepMin,
        areaIds: _selectedAreaIds.toList(),
        createdBy: 'admin',
      );

      final dishId = await _dishService.addDish(newDish);

      // Lưu danh sách nguyên liệu
      for (final item in _addedIngredients) {
        final IngredientModel ing = item['ingredient'];
        final String qtyStr = (item['qtyController'] as TextEditingController).text.trim();
        final String unitStr = (item['unitController'] as TextEditingController).text.trim();
        final double qty = double.tryParse(qtyStr) ?? 1;

        await _dishService.addDishIngredient(
          dishId: dishId,
          ingredientId: ing.id,
          ingredientName: ing.name,
          ingredientImage: ing.image,
          quantity: qty,
          unit: unitStr.isEmpty ? 'g' : unitStr,
        );
      }

      // Lưu các bước chế biến nháp
      for (final step in _draftRecipeSteps) {
        await _dishService.addRecipeStep(
          dishId: dishId,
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
            content: Text('Đã tạo món ăn mới thành công!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi tạo món: $e')),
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
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF191C1D),
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/home');
            }
          },
        ),
        title: const Text(
          'Thêm Món Ăn Mới',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveDish,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: _isSaving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Lưu Món', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // CARD 1: UPLOAD ẢNH MÓN ĂN
              GestureDetector(
                onTap: _pickAndUploadImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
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
                              child: Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
                            )
                          : (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty)
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.network(_uploadedImageUrl!, fit: BoxFit.cover),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.add_a_photo_outlined, size: 42, color: primaryColor),
                                    SizedBox(height: 8),
                                    Text(
                                      'Tải Ảnh Món Ăn',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Khuyên dùng ảnh chất lượng cao sắc nét',
                                      style: TextStyle(color: Colors.grey, fontSize: 12),
                                    ),
                                  ],
                                ),
                ),
              ),
              const SizedBox(height: 20),

              // CARD 2: THÔNG TIN CƠ BẢN & THỜI GIAN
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
                      'Thông Tin Cơ Bản',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                    ),
                    const SizedBox(height: 16),

                    // Tên món ăn
                    TextFormField(
                      controller: _nameController,
                      validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập tên món ăn' : null,
                      decoration: InputDecoration(
                        labelText: 'Tên món ăn *',
                        hintText: 'Ví dụ: Cá hồi Sashimi / Thăn bò Wagyu',
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Thời gian chế biến (phút)
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _prepTimeController,
                            keyboardType: TextInputType.number,
                            validator: (val) => val == null || val.trim().isEmpty ? 'Nhập thời gian' : null,
                            decoration: InputDecoration(
                              labelText: 'Thời gian chế biến (phút) *',
                              hintText: 'Ví dụ: 15',
                              prefixIcon: const Icon(Icons.timer_outlined, color: primaryColor),
                              filled: true,
                              fillColor: const Color(0xFFF8F9FA),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Mô tả ngắn món ăn
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Mô tả ngắn món ăn',
                        hintText: 'Mô tả nguyên liệu tươi ngon, phong cách chế biến...',
                        filled: true,
                        fillColor: const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Khu vực / Quầy chế biến (Cho phép chọn từ nhiều quầy khác nhau)
                    const Text(
                      'Quầy chế biến (Có thể chọn từ nhiều quầy khác nhau) *',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF191C1D)),
                    ),
                    const SizedBox(height: 8),
                    _areas.isEmpty
                        ? Center(child: CircularProgressIndicator(color: primaryColor))
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _areas.where((area) => area.name != 'Công thức').map((area) {
                              final isSelected = _selectedAreaIds.contains(area.id);
                              return FilterChip(
                                selected: isSelected,
                                showCheckmark: true,
                                label: Text(area.name),
                                selectedColor: primaryColor.withAlpha(40),
                                checkmarkColor: primaryColor,
                                backgroundColor: const Color(0xFFF8F9FA),
                                side: BorderSide(color: isSelected ? primaryColor : Colors.grey.shade300),
                                labelStyle: TextStyle(
                                  color: isSelected ? primaryColor : const Color(0xFF191C1D),
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                                onSelected: (bool selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedAreaIds.add(area.id);
                                    } else {
                                      if (_selectedAreaIds.length > 1) {
                                        _selectedAreaIds.remove(area.id);
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Vui lòng chọn ít nhất 1 quầy chế biến')),
                                        );
                                      }
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                    const SizedBox(height: 14),

                    // Trạng thái hiển thị (Đang phục vụ / Tạm ngưng)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Trạng thái thực đơn',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          Row(
                            children: [
                              Text(
                                _isActive ? 'Đang phục vụ' : 'Tạm ngưng',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _isActive ? primaryColor : Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Switch(
                                value: _isActive,
                                activeTrackColor: primaryColor.withAlpha(200),
                                onChanged: (val) {
                                  setState(() => _isActive = val);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // CARD 3: DANH SÁCH NGUYÊN LIỆU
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
                          'Danh Sách Nguyên Liệu',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                        ),
                        TextButton.icon(
                          onPressed: _openSearchLibraryDialog,
                          icon: const Icon(Icons.add, size: 16, color: primaryColor),
                          label: const Text(
                            '+ Tìm Trong Thư Viện',
                            style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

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
                            'Chưa chọn nguyên liệu nào.\nBấm "+ Tìm Trong Thư Viện" để bổ sung!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _addedIngredients.length,
                        itemBuilder: (context, index) {
                          final item = _addedIngredients[index];
                          final IngredientModel ing = item['ingredient'];
                          final TextEditingController qtyCtrl = item['qtyController'];
                          final TextEditingController unitCtrl = item['unitController'];

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: ing.image.isNotEmpty
                                      ? Image.network(ing.image, width: 40, height: 40, fit: BoxFit.cover)
                                      : Container(
                                          width: 40,
                                          height: 40,
                                          color: primaryColor.withAlpha(20),
                                          child: const Icon(Icons.eco, color: primaryColor, size: 20),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(ing.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      if (ing.unit.isNotEmpty)
                                        Text('${ing.unit} ${ing.weight}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  width: 60,
                                  child: TextField(
                                    controller: qtyCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                SizedBox(
                                  width: 45,
                                  child: TextField(
                                    controller: unitCtrl,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                                  tooltip: 'Chỉnh sửa định lượng',
                                  onPressed: () {
                                    _openEditIngredientDialog(index);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                  tooltip: 'Xóa thành phần',
                                  onPressed: () {
                                    setState(() {
                                      _addedIngredients.removeAt(index);
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // CARD 4: QUY TRÌNH CHẾ BIẾN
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
                            'dishName': _nameController.text.isEmpty ? 'Món Ăn Mới' : _nameController.text,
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
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: primaryColor.withAlpha(100), style: BorderStyle.solid),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.format_list_bulleted_rounded, size: 36, color: primaryColor),
                            const SizedBox(height: 8),
                            Text(
                              _draftRecipeSteps.isEmpty
                                  ? 'Thêm Các Bước Chế Biến'
                                  : 'Đã có ${_draftRecipeSteps.length} bước chế biến (Bấm để sửa)',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: primaryColor, fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Thiết lập thứ tự các bước & hình ảnh minh họa',
                              style: TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
