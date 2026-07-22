import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';
import '../services/dish_service.dart';
import '../services/area_service.dart';
import '../models/dish_model.dart';
import '../models/area_model.dart';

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

  DishModel? _dish;
  Uint8List? _selectedImageBytes;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSaving = false;
  bool _isActive = true;

  final Map<String, bool> _areaSelections = {};
  List<AreaModel> _areas = [];
  bool _isInitialized = false;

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

      await _dishService.logDishHistory(
        dishId: _dish!.id,
        userId: 'admin',
        userName: 'Admin',
        action: 'Cập nhật món ăn',
        description: 'Đã cập nhật thông tin, thời gian & hình ảnh cho ${_nameController.text.trim()}',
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
